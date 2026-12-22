// Book a demo: inline validation and a success state.
(function () {
  var form = document.getElementById('demo-form');
  if (!form) return;
  var params = new URLSearchParams(location.search);

  if (params.get('topic') === 'sales') {
    document.getElementById('demo-eyebrow').textContent = 'Talk to sales';
    document.getElementById('demo-title').textContent = 'Tell us about your service team.';
    document.title = 'Talk to sales · FieldOps';
  }
  document.getElementById('plan').value = params.get('plan') || '';

  var rules = {
    name: function (v) { return v.trim() ? '' : 'Enter your name.'; },
    email: function (v) {
      if (!v.trim()) return 'Enter your work email.';
      return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v.trim()) ? '' : 'Enter an email like name@company.com.';
    },
    company: function (v) { return v.trim() ? '' : 'Enter your company name.'; },
    size: function (v) { return v ? '' : 'Choose how many engineers you have.'; }
  };

  function check(field) {
    var message = rules[field.name](field.value);
    var error = document.getElementById(field.name + '-error');
    error.textContent = message;
    field.setAttribute('aria-invalid', String(!!message));
    if (message) field.setAttribute('aria-describedby', error.id);
    else field.removeAttribute('aria-describedby');
    return !message;
  }

  Object.keys(rules).forEach(function (name) {
    var field = form.elements[name];
    field.addEventListener('blur', function () { if (field.value) check(field); });
    field.addEventListener('input', function () {
      if (field.getAttribute('aria-invalid') === 'true') check(field);
    });
  });

  form.addEventListener('submit', function (e) {
    e.preventDefault();
    var firstBad = null;
    Object.keys(rules).forEach(function (name) {
      var field = form.elements[name];
      if (!check(field) && !firstBad) firstBad = field;
    });
    if (firstBad) { firstBad.focus(); return; }

    document.getElementById('success-name').textContent = form.elements.name.value.trim().split(' ')[0];
    document.getElementById('success-email').textContent = form.elements.email.value.trim();
    form.hidden = true;
    var done = document.getElementById('demo-success');
    done.hidden = false;
    done.focus();
  });
})();
