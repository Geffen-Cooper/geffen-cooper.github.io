# Tiny static file server for previewing the site locally (used by .claude/launch.json).
# The site builds its page with JavaScript, so it needs to be served over http:// rather
# than opened as a file. Serves the repo root (this script's parent folder) by default.
param([string]$Root = (Split-Path -Parent $PSScriptRoot), [int]$Port = 8765)
$types = @{ ".html"="text/html"; ".js"="text/javascript"; ".css"="text/css"; ".json"="application/json";
  ".png"="image/png"; ".jpg"="image/jpeg"; ".jpeg"="image/jpeg"; ".gif"="image/gif"; ".svg"="image/svg+xml";
  ".webp"="image/webp"; ".ico"="image/x-icon"; ".mp4"="video/mp4"; ".webm"="video/webm"; ".pdf"="application/pdf" }
$rootFull = [IO.Path]::GetFullPath($Root)
$l = [System.Net.HttpListener]::new(); $l.Prefixes.Add("http://localhost:$Port/"); $l.Start()
Write-Host "Serving $rootFull on http://localhost:$Port/"
while ($l.IsListening) {
  $c = $l.GetContext()
  $p = [Uri]::UnescapeDataString($c.Request.Url.AbsolutePath.TrimStart('/'))
  if (-not $p -or $p.EndsWith('/')) { $p += "index.html" }
  $f = [IO.Path]::GetFullPath((Join-Path $rootFull $p))
  try {
    if ($f.StartsWith($rootFull) -and (Test-Path $f -PathType Leaf)) {
      $b = [IO.File]::ReadAllBytes($f); $e = [IO.Path]::GetExtension($f).ToLower()
      if ($types[$e]) { $c.Response.ContentType = $types[$e] }
      $c.Response.Headers.Add("Cache-Control", "no-store")
      $c.Response.OutputStream.Write($b, 0, $b.Length)
    } else { $c.Response.StatusCode = 404 }
  } catch {}
  $c.Response.Close()
}
