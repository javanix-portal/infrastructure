// The start page: tiles from the same apps.json the app switcher reads (one source of truth). Tile links are the
// apps' sign-in start URLs, so an existing session at the identity provider signs the user in without another click.
;(function () {
  var list = document.getElementById('apps')
  function render(apps) {
    list.textContent = ''
    apps.forEach(function (app) {
      if (!/^https?:\/\//.test(app.url)) return
      var li = document.createElement('li')
      var a = document.createElement('a')
      a.className = 'app'
      a.href = app.url
      var icon
      if (app.icon && /^https?:\/\//.test(app.icon)) {
        icon = document.createElement('img')
        icon.src = app.icon
        icon.alt = ''
        icon.width = icon.height = 48
      } else {
        icon = document.createElement('span')
        icon.className = 'letter'
        icon.textContent = (app.name || '?').charAt(0).toUpperCase()
      }
      var text = document.createElement('span')
      var name = document.createElement('b')
      name.textContent = app.name
      text.appendChild(name)
      if (app.description) {
        var d = document.createElement('span')
        d.textContent = app.description
        text.appendChild(d)
      }
      a.appendChild(icon)
      a.appendChild(text)
      li.appendChild(a)
      list.appendChild(li)
    })
    document.getElementById('note').hidden = list.children.length === 0
  }
  fetch('/apps.json', { headers: { Accept: 'application/json' }, credentials: 'omit' })
    .then(function (r) { return r.ok ? r.json() : Promise.reject(r.status) })
    .then(function (doc) { if (doc && doc.version === 1 && Array.isArray(doc.apps)) render(doc.apps) })
    .catch(function () {})
})()
