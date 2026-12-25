{{flutter_js}}
{{flutter_build_config}}

// Собственный service worker (sw.js) для работы без интернета после
// первого успешного открытия. Стандартный service worker Flutter в 3.50
// устарел и сам себя удаляет, поэтому настройки serviceWorkerSettings
// здесь намеренно не передаются.
function tihoeRegisterServiceWorker() {
  if (!('serviceWorker' in navigator) || !window.isSecureContext) return;
  navigator.serviceWorker.register('sw.js').then(function () {
    return navigator.serviceWorker.ready;
  }).then(function (registration) {
    // Сообщаем service worker, какие файлы реально загрузила страница
    // (в том числе вариант CanvasKit для этого браузера), чтобы всё
    // нужное для запуска без интернета оказалось в кеше.
    var urls = performance.getEntriesByType('resource')
      .map(function (e) { return e.name; })
      .concat([location.href]);
    if (registration.active) {
      registration.active.postMessage({ type: 'cache-urls', urls: urls });
    }
  }).catch(function (e) {
    console.warn('Service worker недоступен:', e);
  });
}

_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine();
    const loading = document.getElementById('loading');
    if (loading) loading.remove();
    await appRunner.runApp();
    // Регистрируем после запуска, чтобы не мешать первой загрузке.
    setTimeout(tihoeRegisterServiceWorker, 1500);
  },
});
