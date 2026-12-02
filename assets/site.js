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

  buttons.forEach(button => {
    button.addEventListener('click', () => {
      const theme = button.dataset.setTheme;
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

  const copy = document.getElementById('copy');
  if (copy) {
    copy.addEventListener('click', async () => {
      const status = document.getElementById('copied');
      const source = document.getElementById('source').textContent;
      try {
        await navigator.clipboard.writeText(source);
        status.textContent = 'Đã sao chép nguồn. Mở Sileo để thêm nguồn.';
      } catch (_) {
        status.textContent = 'Nhấn giữ địa chỉ nguồn phía trên để sao chép.';
      }
    });
  }
})();
