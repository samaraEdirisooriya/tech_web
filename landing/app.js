/*  NextHome Landing Page – app.js
    Connects to Cloudflare Worker API at API_BASE_URL               */

const API_BASE_URL = 'https://api.nexthome-admin.workers.dev';
// For local wrangler dev: const API_BASE_URL = 'http://localhost:8787';

/* ─────────────────────────────────────────
   NAVBAR scroll behaviour
───────────────────────────────────────── */
window.addEventListener('scroll', () => {
  const nav = document.getElementById('navbar');
  nav.classList.toggle('scrolled', window.scrollY > 30);
});

/* ─────────────────────────────────────────
   HAMBURGER MENU (mobile)
───────────────────────────────────────── */
document.getElementById('hamburger').addEventListener('click', function () {
  const links = document.querySelector('.nav-links');
  links.style.display = links.style.display === 'flex' ? 'none' : 'flex';
  links.style.position = 'fixed';
  links.style.top = '68px';
  links.style.left = '0';
  links.style.right = '0';
  links.style.background = 'rgba(255,255,255,0.97)';
  links.style.flexDirection = 'column';
  links.style.padding = '16px 24px';
  links.style.backdropFilter = 'blur(20px)';
  links.style.borderBottom = '1px solid rgba(0,0,0,0.06)';
  links.style.zIndex = '999';
});

/* ─────────────────────────────────────────
   SCROLL REVEAL
───────────────────────────────────────── */
const revealObserver = new IntersectionObserver(
  (entries) => entries.forEach(e => { if (e.isIntersecting) { e.target.classList.add('visible'); revealObserver.unobserve(e.target); } }),
  { threshold: 0.12, rootMargin: '0px 0px -40px 0px' }
);
document.querySelectorAll('.reveal').forEach(el => revealObserver.observe(el));

/* ─────────────────────────────────────────
   COUNTER ANIMATION
───────────────────────────────────────── */
function animateCounter(el, target, suffix) {
  const duration = 1800;
  const start = performance.now();
  const update = (now) => {
    const elapsed = now - start;
    const progress = Math.min(elapsed / duration, 1);
    const eased = 1 - Math.pow(1 - progress, 3);
    el.textContent = Math.floor(eased * target).toLocaleString('ko-KR');
    if (progress < 1) requestAnimationFrame(update);
  };
  requestAnimationFrame(update);
}

const statsObserver = new IntersectionObserver(
  (entries) => entries.forEach(e => {
    if (e.isIntersecting) {
      const num = e.target;
      const target = parseInt(num.dataset.target, 10);
      animateCounter(num, target);
      statsObserver.unobserve(num);
    }
  }),
  { threshold: 0.5 }
);
document.querySelectorAll('.stat-num').forEach(el => statsObserver.observe(el));

/* ─────────────────────────────────────────
   LOAD ANNOUNCEMENTS from Cloudflare Worker
───────────────────────────────────────── */
async function loadAnnouncements() {
  const container = document.getElementById('announcement-list');
  try {
    const res = await fetch(`${API_BASE_URL}/api/announcements`);
    const json = await res.json();
    const items = json.data || json || [];

    if (!items.length) {
      container.innerHTML = '<p style="text-align:center;color:#8B95A1;padding:32px 0">등록된 공지사항이 없습니다.</p>';
      return;
    }

    container.innerHTML = items.slice(0, 5).map(item => {
      const dateStr = (item.created_at || item.date || '').substring(0, 10);
      const [y, m, d] = dateStr.split('-');
      const tag = item.category || item.tag || '공지';
      return `
        <a class="announcement-item reveal" href="${item.link || '#'}">
          <div class="ann-date">${m || '--'}<br/>${d || '--'}</div>
          <div class="ann-body">
            <span class="ann-tag">${tag}</span>
            <p class="ann-title">${item.title || ''}</p>
            <p class="ann-preview">${(item.content || item.preview || '').substring(0, 70)}...</p>
          </div>
        </a>`;
    }).join('');

    // Re-observe new elements for reveal animation
    container.querySelectorAll('.reveal').forEach(el => revealObserver.observe(el));
  } catch {
    container.innerHTML = `
      <a class="announcement-item">
        <div class="ann-date">03<br/>18</div>
        <div class="ann-body">
          <span class="ann-tag">공지</span>
          <p class="ann-title">스마트 허브 Pro V3 출시 안내</p>
          <p class="ann-preview">Wi-Fi 7을 지원하는 차세대 허브가 출시되었습니다. 기존 사용자 할인 혜택을 확인하세요.</p>
        </div>
      </a>
      <a class="announcement-item">
        <div class="ann-date">03<br/>10</div>
        <div class="ann-body">
          <span class="ann-tag">이벤트</span>
          <p class="ann-title">봄맞이 설치비 무료 캠페인</p>
          <p class="ann-preview">4월 30일까지 전 제품 설치비가 무료입니다. 지금 신청하세요.</p>
        </div>
      </a>`;
    container.querySelectorAll('.reveal').forEach(el => revealObserver.observe(el));
  }
}

/* ─────────────────────────────────────────
   CONTACT FORM SUBMIT
───────────────────────────────────────── */
document.getElementById('contactForm').addEventListener('submit', async function (e) {
  e.preventDefault();
  const btn = document.getElementById('submitBtn');
  const txtEl = document.getElementById('submitText');
  const success = document.getElementById('form-success');
  const error = document.getElementById('form-error');

  txtEl.textContent = '전송 중…';
  btn.disabled = true;
  success.classList.add('hidden');
  error.classList.add('hidden');

  const payload = {
    name:    document.getElementById('cf-name').value,
    phone:   document.getElementById('cf-phone').value,
    email:   document.getElementById('cf-email').value,
    message: document.getElementById('cf-message').value,
  };

  try {
    const res = await fetch(`${API_BASE_URL}/api/contact`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
    });
    if (!res.ok) throw new Error('server error');
    success.classList.remove('hidden');
    this.reset();
  } catch {
    error.classList.remove('hidden');
  } finally {
    txtEl.textContent = '문의 보내기 →';
    btn.disabled = false;
  }
});

/* ─────────────────────────────────────────
   AI CHATBOT
───────────────────────────────────────── */
let chatHistory = [];

function toggleChat() {
  const widget = document.getElementById('chatWidget');
  widget.classList.toggle('open');
  if (widget.classList.contains('open')) {
    setTimeout(() => document.getElementById('chatInput').focus(), 100);
  }
}

function openChat() {
  const widget = document.getElementById('chatWidget');
  widget.classList.add('open');
  setTimeout(() => document.getElementById('chatInput').focus(), 100);
}

function appendMsg(text, role) {
  const container = document.getElementById('chatMessages');
  const div = document.createElement('div');
  div.className = `chat-msg ${role}`;
  div.innerHTML = `<div class="chat-bubble">${text}</div>`;
  container.appendChild(div);
  container.scrollTop = container.scrollHeight;
  return div;
}

async function sendChatMessage() {
  const input = document.getElementById('chatInput');
  const msg = input.value.trim();
  if (!msg) return;

  input.value = '';
  appendMsg(msg, 'user');
  chatHistory.push({ role: 'user', content: msg });

  // Typing indicator
  const typingDiv = appendMsg('…', 'bot');

  try {
    const res = await fetch(`${API_BASE_URL}/api/chatbot/chat`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ message: msg, history: chatHistory.slice(-6) }),
    });
    const json = await res.json();
    const reply = json.data?.reply || json.reply || '죄송합니다. 잠시 후 다시 시도해 주세요.';
    typingDiv.querySelector('.chat-bubble').textContent = reply;
    chatHistory.push({ role: 'assistant', content: reply });
  } catch {
    typingDiv.querySelector('.chat-bubble').textContent = '현재 AI 서비스에 연결할 수 없습니다. 전화(1588-0000) 또는 문의 양식을 이용해 주세요.';
  }
}

/* ─────────────────────────────────────────
   INITIALISE
───────────────────────────────────────── */
document.addEventListener('DOMContentLoaded', () => {
  loadAnnouncements();
});
