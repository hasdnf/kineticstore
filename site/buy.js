(function () {
  var cfg = window.STORE || {};
  document.querySelectorAll('[data-buy]').forEach(function (el) {
    var p = el.getAttribute('data-buy');
    var url = cfg[p];
    if (url) {
      el.href = url;
    } else {
      el.setAttribute('aria-disabled', 'true');
      el.removeAttribute('href');
      el.textContent = 'Checkout opening soon';
    }
  });
})();
