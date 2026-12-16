// UDL Course Extension — Early slide initializer (loaded in <head>)
// Hooks AsciinemaPlayer to read embedded .cast payloads from window.__UDL_CASTS
// and applies saved notes-view / dark-mode classes before body scripts run.
(function() {
  function hookPlayer(ap) {
    if (ap && ap.create && !ap.__udl_hooked) {
      ap.__udl_hooked = true;
      var orig = ap.create;
      ap.create = function(src, el, opts) {
        if (typeof src === 'string' && window.__UDL_CASTS && window.__UDL_CASTS[src]) {
          src = { data: window.__UDL_CASTS[src] };
        }
        return orig.call(this, src, el, opts);
      };
    }
  }
  if (window.AsciinemaPlayer) {
    hookPlayer(window.AsciinemaPlayer);
  } else {
    var _ap;
    Object.defineProperty(window, 'AsciinemaPlayer', {
      configurable: true,
      enumerable: true,
      get: function() { return _ap; },
      set: function(val) {
        _ap = val;
        hookPlayer(_ap);
      }
    });
  }
})();

(function() {
  var root = document.documentElement;
  try {
    var params = new URLSearchParams(window.location.search);
    if (params.get('vista') === 'apunts') {
      localStorage.setItem('udl_slide_notesview', '1');
    } else if (params.get('vista') === 'diapos') {
      localStorage.setItem('udl_slide_notesview', '0');
    } else if (localStorage.getItem('udl_slide_notesview') === null && window.innerWidth < 860) {
      localStorage.setItem('udl_slide_notesview', '1');
    }
    if (localStorage.getItem('udl_slide_notesview') === '1') {
      root.classList.add('udl-notes-html');
      if (window.innerWidth >= 1100) {
        root.classList.add('udl-has-docked-toc');
      }
    }
    var qScheme = localStorage.getItem('quarto-color-scheme');
    var savedDark = localStorage.getItem('udl_slide_dark');
    var isDark = qScheme === 'alternate' || (qScheme === null && (savedDark === '1' || (savedDark === null && window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches)));
    if (isDark) root.classList.add('udl-slide-dark');
  } catch (e) {}
})();
