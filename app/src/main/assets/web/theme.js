/* Bae best bae cuisine : thème sombre / clair / système, choisi dans Réglages et mémorisé sur ce téléphone.
   Chargé dans <head> avant l'affichage : pas d'éclair sombre en thème clair (utile sur les écrans E-Ink). */
(function () {
  "use strict";
  const KEY = "toque.theme";
  const media = window.matchMedia ? window.matchMedia("(prefers-color-scheme: light)") : null;
  function choice() { try { const v = localStorage.getItem(KEY); return v === "light" || v === "system" ? v : "dark"; } catch (_) { return "dark"; } }
  function apply() {
    const c = choice();
    const light = c === "light" || (c === "system" && media && media.matches);
    document.documentElement.dataset.theme = light ? "light" : "dark";
    const m = document.querySelector('meta[name="theme-color"]');
    if (m) m.setAttribute("content", light ? "#FFFFFF" : "#0E0F10");
  }
  function set(c) { try { if (c === "dark") localStorage.removeItem(KEY); else localStorage.setItem(KEY, c); } catch (_) {} apply(); }
  if (media && media.addEventListener) media.addEventListener("change", apply);
  apply();
  window.Theme = { choice, set };
})();
