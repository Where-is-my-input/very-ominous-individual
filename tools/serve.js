// Serves a Web build on this PC only, to try it: node tools/serve.js <folder> [port] [minutes]
// It quits by itself, after 10 minutes if not told otherwise.
const http = require("http")
const fs = require("fs")
const path = require("path")

const root = path.resolve(process.argv[2] || "build/release/check/web")
const port = Number(process.argv[3] || 8069)
const minutes = Number(process.argv[4] || 10)
const kinds = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".png": "image/png" }

http.createServer((request, response) => {
	const asked = decodeURIComponent(new URL(request.url, "http://localhost").pathname)
	const file = path.join(root, asked === "/" ? "index.html" : asked)
	if (!file.startsWith(root + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
		response.writeHead(404).end()
		return
	}
	response.writeHead(200, { "Content-Type": kinds[path.extname(file)] || "application/octet-stream", "Content-Length": fs.statSync(file).size, "Cache-Control": "no-store" })
	fs.createReadStream(file).pipe(response)
}).listen(port, "127.0.0.1", () => console.log(`http://localhost:${port}/ for ${minutes} minutes: ${root}`))
setTimeout(() => process.exit(0), minutes * 60000)
