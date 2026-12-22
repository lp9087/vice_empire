#!/bin/zsh
set -eu
cd "$HOME"
export PATH="$HOME/.nvm/versions/node/v20.19.4/bin:$PATH"
export GODOT_PATH="$HOME/Downloads/Godot.app/Contents/MacOS/Godot"
if [[ ! -x "$GODOT_PATH" ]]; then
  export GODOT_PATH="/Applications/Godot.app/Contents/MacOS/Godot"
fi
"$GODOT_PATH" --version
node_bin="$(command -v node)"
folder="$HOME/Library/Application Support/Codex-Godot-MCP"
server="$folder/node_modules/@coding-solo/godot-mcp/build/index.js"
npm install --prefix "$folder" --no-audit --no-fund --ignore-scripts --save-exact @coding-solo/godot-mcp@0.1.1
"$node_bin" - "$server" <<'JS'
const {spawn} = require('node:child_process');
const app = spawn(process.execPath, [process.argv[2]], {stdio: ['pipe', 'pipe', 'inherit']});
const send = data => app.stdin.write(JSON.stringify({jsonrpc:'2.0', ...data})+'\n');
const timer = setTimeout(() => app.kill(), 20000);
let ok = false;
app.on('exit', () => {clearTimeout(timer);process.exitCode = ok ? 0 : 1});
require('node:readline').createInterface({input:app.stdout}).on('line', line => {
  if (!line.startsWith('{')) return;
  const reply=JSON.parse(line);
  if (reply.error || reply.result?.isError) {console.error(line);app.kill();return}
  if (reply.id===1) {
    send({method:'notifications/initialized'});
    send({id:2,method:'tools/call',params:{name:'get_godot_version',arguments:{}}});
  } else if (reply.id===2) {
    const version=reply.result.content[0].text;
    console.log("Godot MCP:", version);
    ok=/4\.\d+/.test(version);
    app.kill();
  }
});
send({id:1,method:'initialize',params:{protocolVersion:'2024-11-05',capabilities:{},clientInfo:{name:'godot-check',version:'1.0'}}});
JS
codex mcp add godot --env "GODOT_PATH=$GODOT_PATH" -- "$node_bin" "$server"
codex mcp get godot
echo "Готово. Для подключения Godot MCP открой новый чат в Codex."
