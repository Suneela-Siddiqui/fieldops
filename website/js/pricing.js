// Pricing page: switch prices between monthly and yearly billing.
(function () {
  var buttons = document.querySelectorAll('[data-period]');
  function show(period) {
    buttons.forEach(function (b) { b.setAttribute('aria-pressed', String(b.dataset.period === period)); });
    document.querySelectorAll('[data-monthly]').forEach(function (el) {
      el.textContent = el.dataset[period];
    });
  }
  buttons.forEach(function (b) {
    b.addEventListener('click', function () { show(b.dataset.period); });
  });
})();
