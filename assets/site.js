(() => {
  'use strict';
  const root = document.documentElement;
  const storageKey = 'sen-repo-theme';
  const systemTheme = window.matchMedia('(prefers-color-scheme: dark)');
  const buttons = document.querySelectorAll('[data-set-theme]');

  function updateThemeControls() {
    const theme = root.dataset.theme || (systemTheme.matches ? 'dark' : 'light');
    buttons.forEach(button => {
      button.setAttribute('aria-pressed', String(button.dataset.setTheme === theme));
    });
    const meta = document.querySelector('meta[name="theme-color"]');
    if (meta) meta.content = theme === 'dark' ? '#0a1c14' : '#f1f8f4';
  }

  const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
  let themeTimer;
  function enableThemeTransition() {
    if (reducedMotion.matches) return;
    root.classList.add('theme-transition');
    window.clearTimeout(themeTimer);
    themeTimer = window.setTimeout(() => root.classList.remove('theme-transition'), 280);
  }

  buttons.forEach(button => {
    button.addEventListener('click', () => {
      const theme = button.dataset.setTheme;
      enableThemeTransition();
      root.dataset.theme = theme;
      try { localStorage.setItem(storageKey, theme); } catch (_) { /* Session theme still works. */ }
      updateThemeControls();
    });
  });
  if (systemTheme.addEventListener) systemTheme.addEventListener('change', updateThemeControls);
  else systemTheme.addListener(updateThemeControls);
  window.addEventListener('storage', event => {
    if (event.key !== storageKey) return;
    if (event.newValue === 'light' || event.newValue === 'dark') root.dataset.theme = event.newValue;
    else delete root.dataset.theme;
    updateThemeControls();
  });
  updateThemeControls();

  // Keep native details semantics, with a fallback for older Safari lacking details[name].
  const handbook = document.getElementById('handbook');
  if (handbook) {
    const topics = Array.from(handbook.querySelectorAll('.handbook-topic'));
    topics.forEach(topic => {
      const summary = topic.querySelector('summary');
      if (!summary) return;
      summary.addEventListener('click', event => {
        if (event.defaultPrevented || topic.open) return;
        const previous = summary.getBoundingClientRect();
        let closed = false;
        topics.forEach(other => {
          if (other !== topic && other.open) {
            other.open = false;
            closed = true;
          }
        });
        // Closing a section above the tapped row must not pull that row off screen.
        if (closed && previous.bottom > 0 && previous.top < window.innerHeight) {
          const delta = summary.getBoundingClientRect().top - previous.top;
          if (Math.abs(delta) > 1) window.scrollBy(0, delta);
        }
      });
    });
  }

  // A single compositor-friendly bar, updated at most once per animation frame.
  const progress = document.createElement('div');
  progress.className = 'reading-progress';
  progress.setAttribute('aria-hidden', 'true');
  document.body.appendChild(progress);
  let progressFrame = null;
  function updateProgress() {
    progressFrame = null;
    const max = Math.max(0, root.scrollHeight - root.clientHeight);
    const fraction = max ? Math.max(0, Math.min(1, window.scrollY / max)) : 0;
    progress.style.transform = 'scaleX(' + fraction + ')';
  }
  function scheduleProgress() {
    if (progressFrame === null) progressFrame = window.requestAnimationFrame(updateProgress);
  }
  window.addEventListener('scroll', scheduleProgress, { passive: true });
  window.addEventListener('resize', scheduleProgress, { passive: true });
  window.addEventListener('pageshow', scheduleProgress);
  window.addEventListener('load', scheduleProgress);
  document.addEventListener('toggle', scheduleProgress, true);
  if (window.visualViewport) window.visualViewport.addEventListener('resize', scheduleProgress, { passive: true });
  if ('ResizeObserver' in window) {
    const shell = document.querySelector('.shell');
    if (shell) new ResizeObserver(scheduleProgress).observe(shell);
  }
  scheduleProgress();

  const copy = document.getElementById('copy');
  if (copy) {
    let copyAttempt = 0;
    copy.addEventListener('click', async () => {
      const attempt = ++copyAttempt;
      const status = document.getElementById('copied');
      const source = document.getElementById('source').textContent;
      try {
        await navigator.clipboard.writeText(source);
        if (attempt !== copyAttempt) return;
        copy.classList.add('is-copied');
        status.textContent = 'Đã sao chép nguồn. Mở Sileo để thêm nguồn.';
      } catch (_) {
        if (attempt !== copyAttempt) return;
        copy.classList.remove('is-copied');
        status.textContent = 'Nhấn giữ địa chỉ nguồn phía trên để sao chép.';
      }
    });
  }
})();
