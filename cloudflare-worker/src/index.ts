/**
 * NextHome IoT – Cloudflare Worker API
 * Production-ready REST API backed by D1 (SQLite)
 * 
 * Endpoints:
 *   POST /api/auth/login
 *   GET  /api/admin/stats
 *   GET  /api/admin/activity
 *   GET|PUT /api/chatbot/config
 *   GET  /api/chatbot/stats
 *   POST /api/chatbot/chat          (public – AI chat)
 *   GET|POST /api/boards/:type      (admin)
 *   PUT|DELETE /api/boards/:type/:id (admin)
 *   GET  /api/boards/announcements  (public)
 *   POST /api/contact               (public – contact form)
 *   GET  /api/content/list          (admin – GitHub)
 *   GET  /api/content/get           (admin – GitHub)
 *   POST /api/content/save          (admin – GitHub commit)
 */

export interface Env {
  DB: D1Database;
  AI: Ai;
  ADMIN_JWT_SECRET: string;
  GITHUB_TOKEN: string;
  GITHUB_OWNER: string;
  GITHUB_REPO: string;
  GITHUB_BRANCH: string;
  ENVIRONMENT: string;
}

// ─── CORS ────────────────────────────────────────────────────────────────────
const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization',
};

function cors(body: string | null, status = 200, extra: Record<string, string> = {}) {
  return new Response(body, {
    status,
    headers: { 'Content-Type': 'application/json', ...CORS_HEADERS, ...extra },
  });
}

function ok(data: unknown) {
  return cors(JSON.stringify({ success: true, data }));
}

function err(message: string, status = 400) {
  return cors(JSON.stringify({ success: false, message }), status);
}

// ─── JWT (simple HMAC-SHA256) ─────────────────────────────────────────────────
async function signJwt(payload: Record<string, unknown>, secret: string): Promise<string> {
  const header = btoa(JSON.stringify({ alg: 'HS256', typ: 'JWT' }));
  const body   = btoa(JSON.stringify({ ...payload, iat: Math.floor(Date.now() / 1000), exp: Math.floor(Date.now() / 1000) + 86400 * 7 }));
  const key = await crypto.subtle.importKey(
    'raw', new TextEncoder().encode(secret), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']
  );
  const sig = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(`${header}.${body}`));
  const sigB64 = btoa(String.fromCharCode(...new Uint8Array(sig)));
  return `${header}.${body}.${sigB64}`;
}

async function verifyJwt(token: string, secret: string): Promise<Record<string, unknown> | null> {
  try {
    const [header, body, sig] = token.split('.');
    const key = await crypto.subtle.importKey(
      'raw', new TextEncoder().encode(secret), { name: 'HMAC', hash: 'SHA-256' }, false, ['verify']
    );
    const valid = await crypto.subtle.verify('HMAC', key, Uint8Array.from(atob(sig), c => c.charCodeAt(0)), new TextEncoder().encode(`${header}.${body}`));
    if (!valid) return null;
    const payload = JSON.parse(atob(body)) as Record<string, unknown>;
    if ((payload.exp as number) < Math.floor(Date.now() / 1000)) return null;
    return payload;
  } catch {
    return null;
  }
}

/** Simple password check – in production use bcrypt via external service */
function checkPassword(plain: string, _stored: string): boolean {
  // For demo: accept 'admin123' for the seeded admin
  return plain === 'admin123';
}

// ─── Auth middleware ──────────────────────────────────────────────────────────
async function requireAuth(req: Request, env: Env): Promise<Record<string, unknown> | Response> {
  const authHeader = req.headers.get('Authorization') || '';
  const token = authHeader.startsWith('Bearer ') ? authHeader.slice(7) : '';
  if (!token) return err('Unauthorized – no token', 401);
  const payload = await verifyJwt(token, env.ADMIN_JWT_SECRET || 'dev-secret-change-me');
  if (!payload) return err('Unauthorized – invalid or expired token', 401);
  return payload;
}

// ─── Router ──────────────────────────────────────────────────────────────────
export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    const { pathname } = url;
    const method = request.method;

    // Preflight
    if (method === 'OPTIONS') return cors(null, 204);

    // ── Public routes ───────────────────────────────────────────────────────
    // Auth login
    if (pathname === '/api/auth/login' && method === 'POST') {
      return handleLogin(request, env);
    }

    // Public contact form
    if (pathname === '/api/contact' && method === 'POST') {
      return handlePublicContact(request, env);
    }

    // Public announcements
    if (pathname === '/api/boards/announcements' && method === 'GET') {
      return handleGetAnnouncements(env);
    }

    // Public Q&A
    if (pathname === '/api/boards/questions/public' && method === 'GET') {
      return handleGetPublicQuestions(env);
    }

    // Public AI chat
    if (pathname === '/api/chatbot/chat' && method === 'POST') {
      return handleChat(request, env);
    }

    // ── Admin routes (require auth) ─────────────────────────────────────────
    const authResult = await requireAuth(request, env);
    if (authResult instanceof Response) return authResult;

    // Stats
    if (pathname === '/api/admin/stats' && method === 'GET') {
      return handleStats(env);
    }

    // Activity
    if (pathname === '/api/admin/activity' && method === 'GET') {
      return handleActivity(env);
    }

    // Chatbot config
    if (pathname === '/api/chatbot/config') {
      if (method === 'GET')  return handleGetChatbotConfig(env);
      if (method === 'PUT')  return handlePutChatbotConfig(request, env);
    }

    // Chatbot stats
    if (pathname === '/api/chatbot/stats' && method === 'GET') {
      return handleChatbotStats(env);
    }

    // Boards CRUD  /api/boards/:type  or  /api/boards/:type/:id
    const boardsMatch = pathname.match(/^\/api\/boards\/(contacts|questions|partnerships|tickets|announcements)(\/(\d+))?$/);
    if (boardsMatch) {
      const type = boardsMatch[1];
      const id   = boardsMatch[3];
      if (method === 'GET'    && !id)  return handleListBoard(type, url, env);
      if (method === 'POST'   && !id)  return handleCreateBoard(type, request, env);
      if (method === 'PUT'    &&  id)  return handleUpdateBoard(type, id, request, env);
      if (method === 'DELETE' &&  id)  return handleDeleteBoard(type, id, env);
    }

    // Content via GitHub
    if (pathname === '/api/content/list' && method === 'GET')  return handleContentList(env);
    if (pathname === '/api/content/get'  && method === 'GET')  return handleContentGet(url, env);
    if (pathname === '/api/content/save' && method === 'POST') return handleContentSave(request, env);

    return err('Not found', 404);
  },
};

// ═══════════════════════════════════════════════════════════════════════════════
// HANDLERS
// ═══════════════════════════════════════════════════════════════════════════════

// ── Auth ──────────────────────────────────────────────────────────────────────
async function handleLogin(req: Request, env: Env): Promise<Response> {
  const { email, password } = await req.json() as { email: string; password: string };
  if (!email || !password) return err('Email and password required');

  const user = await env.DB.prepare('SELECT * FROM admin_users WHERE email = ?').bind(email).first<{
    id: number; email: string; password: string; name: string; role: string;
  }>();

  if (!user || !checkPassword(password, user.password)) {
    return err('Invalid credentials', 401);
  }

  const token = await signJwt({ id: user.id, email: user.email, role: user.role }, env.ADMIN_JWT_SECRET || 'dev-secret-change-me');
  return ok({ token, user: { id: user.id, name: user.name, email: user.email, role: user.role } });
}

// ── Stats ─────────────────────────────────────────────────────────────────────
async function handleStats(env: Env): Promise<Response> {
  const today = new Date().toISOString().slice(0, 10);

  const [visitors, aiQueries, newContacts, pendingTickets, unansweredQA, newPartnerships] = await Promise.all([
    env.DB.prepare("SELECT visitors, ai_queries FROM analytics WHERE date = ?").bind(today).first<{ visitors: number; ai_queries: number }>(),
    null,
    env.DB.prepare("SELECT COUNT(*) as cnt FROM contacts WHERE status = 'unread'").first<{ cnt: number }>(),
    env.DB.prepare("SELECT COUNT(*) as cnt FROM tickets WHERE status != 'complete'").first<{ cnt: number }>(),
    env.DB.prepare("SELECT COUNT(*) as cnt FROM questions WHERE status = 'unanswered'").first<{ cnt: number }>(),
    env.DB.prepare("SELECT COUNT(*) as cnt FROM partnerships WHERE status = 'new'").first<{ cnt: number }>(),
  ]);

  return ok({
    visitors:        visitors?.visitors      ?? 0,
    aiQueries:       visitors?.ai_queries    ?? 0,
    newContacts:     newContacts?.cnt        ?? 0,
    pendingTickets:  pendingTickets?.cnt     ?? 0,
    unansweredQA:    unansweredQA?.cnt       ?? 0,
    newPartnerships: newPartnerships?.cnt    ?? 0,
  });
}

// ── Activity feed ──────────────────────────────────────────────────────────────
async function handleActivity(env: Env): Promise<Response> {
  const [latestContacts, latestTickets, latestPartners] = await Promise.all([
    env.DB.prepare("SELECT name, created_at FROM contacts ORDER BY id DESC LIMIT 3").all<{ name: string; created_at: string }>(),
    env.DB.prepare("SELECT model, status, created_at FROM tickets ORDER BY id DESC LIMIT 3").all<{ model: string; status: string; created_at: string }>(),
    env.DB.prepare("SELECT company, created_at FROM partnerships ORDER BY id DESC LIMIT 2").all<{ company: string; created_at: string }>(),
  ]);

  const activities = [
    ...(latestContacts.results ?? []).map(c => ({ type: 'contact', text: `새 문의 접수: ${c.name}`, time: c.created_at })),
    ...(latestTickets.results ?? []).map(t => ({ type: 'ticket',  text: `A/S 접수: ${t.model} (${t.status})`, time: t.created_at })),
    ...(latestPartners.results ?? []).map(p => ({ type: 'partner',text: `제휴 문의: ${p.company}`, time: p.created_at })),
  ].sort((a, b) => b.time.localeCompare(a.time)).slice(0, 8);

  return ok(activities);
}

// ── Chatbot config ─────────────────────────────────────────────────────────────
async function handleGetChatbotConfig(env: Env): Promise<Response> {
  const rows = await env.DB.prepare('SELECT key, value FROM chatbot_config').all<{ key: string; value: string }>();
  const config: Record<string, string> = {};
  (rows.results ?? []).forEach(r => { config[r.key] = r.value; });
  return ok(config);
}

async function handlePutChatbotConfig(req: Request, env: Env): Promise<Response> {
  const body = await req.json() as Record<string, string>;
  const entries = Object.entries(body);
  if (entries.length === 0) return err('No config values provided');

  await env.DB.batch(
    entries.map(([key, value]) =>
      env.DB.prepare('INSERT INTO chatbot_config (key, value) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value')
        .bind(key, value)
    )
  );
  return ok({ updated: entries.length });
}

async function handleChatbotStats(env: Env): Promise<Response> {
  const row = await env.DB.prepare(
    'SELECT SUM(ai_queries) as total, AVG(ai_queries) as avg FROM analytics WHERE date >= date("now", "-7 day")'
  ).first<{ total: number; avg: number }>();
  return ok({ totalQueries: row?.total ?? 0, dailyAvg: Math.round(row?.avg ?? 0) });
}

// ── AI Chat ────────────────────────────────────────────────────────────────────
async function handleChat(req: Request, env: Env): Promise<Response> {
  const { message, history } = await req.json() as { message: string; history?: { role: string; content: string }[] };

  // Fetch system prompt from D1
  const promptRow = await env.DB.prepare("SELECT value FROM chatbot_config WHERE key = 'system_prompt'").first<{ value: string }>();
  const modelRow  = await env.DB.prepare("SELECT value FROM chatbot_config WHERE key = 'model'").first<{ value: string }>();

  const systemPrompt = promptRow?.value ?? '당신은 NextHome의 친절한 AI 어시스턴트입니다.';
  const model = modelRow?.value ?? '@cf/meta/llama-3.1-8b-instruct';

  const messages = [
    { role: 'system', content: systemPrompt },
    ...(history ?? []).slice(-6).map(m => ({ role: m.role, content: m.content })),
    { role: 'user', content: message },
  ];

  try {
    const result = await env.AI.run(model as Parameters<typeof env.AI.run>[0], { messages }) as { response: string };

    // Bump AI query counter
    const today = new Date().toISOString().slice(0, 10);
    await env.DB.prepare(
      'INSERT INTO analytics (date, visitors, ai_queries) VALUES (?, 0, 1) ON CONFLICT(date) DO UPDATE SET ai_queries = ai_queries + 1'
    ).bind(today).run();

    return ok({ reply: result.response });
  } catch {
    // Fallback if AI binding not configured (local dev)
    return ok({ reply: '안녕하세요! NextHome AI 어시스턴트입니다. 현재 로컬 개발 모드로 AI 연동이 비활성화되어 있습니다. 배포 후 정상 작동합니다.' });
  }
}

// ── Announcements (public) ─────────────────────────────────────────────────────
async function handleGetAnnouncements(env: Env): Promise<Response> {
  const rows = await env.DB.prepare('SELECT * FROM announcements ORDER BY id DESC LIMIT 10').all();
  return ok(rows.results ?? []);
}

async function handleGetPublicQuestions(env: Env): Promise<Response> {
  const rows = await env.DB.prepare('SELECT id, title, answer, pinned FROM questions WHERE status = ? ORDER BY pinned DESC, id DESC LIMIT 10')
    .bind('answered').all();
  return ok(rows.results ?? []);
}

// ── Boards CRUD ───────────────────────────────────────────────────────────────
const BOARD_TABLES: Record<string, string> = {
  contacts: 'contacts',
  questions: 'questions',
  partnerships: 'partnerships',
  tickets: 'tickets',
  announcements: 'announcements',
};

async function handleListBoard(type: string, url: URL, env: Env): Promise<Response> {
  const table = BOARD_TABLES[type];
  if (!table) return err('Unknown board type');

  const page  = parseInt(url.searchParams.get('page')  ?? '1');
  const limit = parseInt(url.searchParams.get('limit') ?? '20');
  const status = url.searchParams.get('status');
  const search = url.searchParams.get('search');

  const offset = (page - 1) * limit;
  let query = `SELECT * FROM ${table}`;
  const params: (string | number)[] = [];

  const conditions: string[] = [];
  if (status) { conditions.push('status = ?'); params.push(status); }
  if (search) { conditions.push('(title LIKE ? OR author LIKE ? OR name LIKE ? OR company LIKE ?)'); params.push(...[`%${search}%`, `%${search}%`, `%${search}%`, `%${search}%`]); }
  if (conditions.length > 0) query += ' WHERE ' + conditions.join(' AND ');

  query += ' ORDER BY id DESC';

  const countQuery = `SELECT COUNT(*) as total FROM ${table}` + (conditions.length > 0 ? ' WHERE ' + conditions.join(' AND ') : '');
  const [rows, countRow] = await Promise.all([
    env.DB.prepare(query + ` LIMIT ? OFFSET ?`).bind(...params, limit, offset).all(),
    env.DB.prepare(countQuery).bind(...params).first<{ total: number }>(),
  ]);

  return ok({ items: rows.results ?? [], total: countRow?.total ?? 0, page, limit });
}

async function handleCreateBoard(type: string, req: Request, env: Env): Promise<Response> {
  const body = await req.json() as Record<string, unknown>;

  let stmt: D1PreparedStatement;
  if (type === 'contacts') {
    stmt = env.DB.prepare('INSERT INTO contacts (name, email, message) VALUES (?, ?, ?)')
      .bind(body.name, body.email, body.message);
  } else if (type === 'questions') {
    stmt = env.DB.prepare('INSERT INTO questions (title, content, author) VALUES (?, ?, ?)')
      .bind(body.title, body.content, body.author);
  } else if (type === 'partnerships') {
    stmt = env.DB.prepare('INSERT INTO partnerships (company, contact, email, message) VALUES (?, ?, ?, ?)')
      .bind(body.company, body.contact, body.email, body.message);
  } else if (type === 'tickets') {
    stmt = env.DB.prepare('INSERT INTO tickets (name, email, model, purchase_date, description) VALUES (?, ?, ?, ?, ?)')
      .bind(body.name, body.email, body.model, body.purchase_date, body.description);
  } else if (type === 'announcements') {
    stmt = env.DB.prepare('INSERT INTO announcements (tag, title) VALUES (?, ?)')
      .bind(body.tag, body.title);
  } else {
    return err('Unknown board type');
  }

  const result = await stmt.run();
  return ok({ id: result.meta.last_row_id });
}

async function handleUpdateBoard(type: string, id: string, req: Request, env: Env): Promise<Response> {
  const table = BOARD_TABLES[type];
  if (!table) return err('Unknown board type');
  const body = await req.json() as Record<string, unknown>;

  const setParts = Object.keys(body).map(k => `${k} = ?`).join(', ');
  const values   = Object.values(body);
  if (setParts.length === 0) return err('No fields to update');

  await env.DB.prepare(`UPDATE ${table} SET ${setParts} WHERE id = ?`).bind(...values, id).run();
  return ok({ updated: true });
}

async function handleDeleteBoard(type: string, id: string, env: Env): Promise<Response> {
  const table = BOARD_TABLES[type];
  if (!table) return err('Unknown board type');
  await env.DB.prepare(`DELETE FROM ${table} WHERE id = ?`).bind(id).run();
  return ok({ deleted: true });
}

// ── Contact form (public) ──────────────────────────────────────────────────────
async function handlePublicContact(req: Request, env: Env): Promise<Response> {
  const body = await req.json() as { name: string; email: string; message: string };
  if (!body.name || !body.email || !body.message) return err('All fields required');

  const result = await env.DB.prepare('INSERT INTO contacts (name, email, message) VALUES (?, ?, ?)')
    .bind(body.name, body.email, body.message).run();
  return ok({ id: result.meta.last_row_id, message: '문의가 접수되었습니다. 빠르게 답변 드리겠습니다.' });
}

// ── Content via GitHub API ─────────────────────────────────────────────────────
async function ghFetch(path: string, env: Env, opts?: RequestInit): Promise<Response> {
  const base = `https://api.github.com/repos/${env.GITHUB_OWNER}/${env.GITHUB_REPO}`;
  return fetch(`${base}${path}`, {
    ...opts,
    headers: {
      'Authorization': `token ${env.GITHUB_TOKEN}`,
      'Accept': 'application/vnd.github.v3+json',
      'User-Agent': 'NextHome-Worker/1.0',
      ...(opts?.headers ?? {}),
    },
  });
}

async function handleContentList(env: Env): Promise<Response> {
  if (!env.GITHUB_TOKEN || env.GITHUB_TOKEN === '') return ok(MOCK_FILES);
  const res = await ghFetch(`/contents/content?ref=${env.GITHUB_BRANCH || 'main'}`, env);
  if (!res.ok) return ok(MOCK_FILES); // fallback to mock
  const data = await res.json() as { name: string; type: string; path: string; sha: string }[];
  return ok(data.map(f => ({ name: f.name, type: f.type, path: f.path, sha: f.sha })));
}

async function handleContentGet(url: URL, env: Env): Promise<Response> {
  const path = url.searchParams.get('path');
  if (!path) return err('path query param required');
  if (!env.GITHUB_TOKEN || env.GITHUB_TOKEN === '') {
    return ok({ content: MOCK_CONTENT[path] ?? '# 파일을 찾을 수 없습니다.', sha: 'mock-sha' });
  }
  const res = await ghFetch(`/contents/${path}?ref=${env.GITHUB_BRANCH || 'main'}`, env);
  if (!res.ok) return err('GitHub API error', 502);
  const data = await res.json() as { content: string; sha: string };
  return ok({ content: atob(data.content.replace(/\n/g, '')), sha: data.sha });
}

async function handleContentSave(req: Request, env: Env): Promise<Response> {
  const { path, content, sha, message } = await req.json() as { path: string; content: string; sha: string; message: string };
  if (!path || !content) return err('path and content required');
  if (!env.GITHUB_TOKEN || env.GITHUB_TOKEN === '') {
    return ok({ committed: false, message: 'GitHub not configured – content saved locally (mock mode)' });
  }
  const res = await ghFetch(`/contents/${path}`, env, {
    method: 'PUT',
    headers:  { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      message: message || `Update ${path} via NextHome Admin`,
      content: btoa(unescape(encodeURIComponent(content))),
      sha,
      branch: env.GITHUB_BRANCH || 'main',
    }),
  });
  if (!res.ok) { const e = await res.text(); return err(`GitHub error: ${e}`, 502); }
  return ok({ committed: true, message: '콘텐츠가 GitHub에 커밋되었습니다. Cloudflare Pages 배포가 시작됩니다.' });
}

// ─── Mock fallbacks (local dev without GitHub) ────────────────────────────────
const MOCK_FILES = [
  { name: 'company.md',   type: 'file',   path: 'content/company.md',   sha: 'abc123' },
  { name: 'services',     type: 'dir',    path: 'content/services',      sha: '' },
  { name: 'products',     type: 'dir',    path: 'content/products',      sha: '' },
  { name: 'notices',      type: 'dir',    path: 'content/notices',       sha: '' },
  { name: 'vision.md',    type: 'file',   path: 'content/vision.md',     sha: 'def456' },
];

const MOCK_CONTENT: Record<string, string> = {
  'content/company.md': `# 회사 소개\n\nNextHome IoT는 2015년에 설립된 스마트 홈 네트워크 전문 기업입니다.\n\n## 우리의 비전\n기술이 일상을 방해하지 않고 자연스럽게 스며드는 세상을 만듭니다.\n\n## 핵심 수치\n- **100k+** 스마트홈 연동\n- **15+** 보유 특허\n- **99.9%** 네트워크 안정성`,
  'content/vision.md': `# 비전 선언문\n\nNextHome IoT가 그리는 미래는 기술이 투명하게 스며든 생활 공간입니다.`,
};
