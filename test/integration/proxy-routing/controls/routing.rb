# frozen_string_literal: true

describe command('apache2ctl -t') do
  its('exit_status') { should eq 0 }
end

describe file('/etc/apache2/mods-enabled/proxy_balancer.conf') do
  its('content') { should include('hcmethod=GET hcuri=/ hcinterval=5') }
end

describe command("curl -fsS -H 'Host: routes.example.test' http://127.0.0.1/") do
  its('stdout') { should eq 'Hello World' }
end

describe command("curl -fsS -H 'Host: routes.example.test' http://127.0.0.1/api/") do
  its('stdout') { should eq 'Hello from API' }
end

describe command("curl -fsS -H 'Host: shop.example.test' http://127.0.0.1/index.php") do
  its('stdout') { should eq 'Hello from TCP' }
end

# One loopback server and the RFC 6455 example handshake.
handshake = <<~'PYTHON'
  python3 - <<'PY'
  from http.client import HTTPConnection
  from http.server import BaseHTTPRequestHandler, HTTPServer
  from threading import Thread

  class Upgrade(BaseHTTPRequestHandler):
      protocol_version = 'HTTP/1.1'
      def do_GET(self):
          if self.path != '/room' or self.headers.get('Upgrade', '').lower() != 'websocket':
              self.send_error(400)
              return
          self.send_response(101)
          self.send_header('Upgrade', 'websocket')
          self.send_header('Connection', 'Upgrade')
          self.send_header('Sec-WebSocket-Accept', 's3pPLMBiTxaQ9kYGzzhZRbK+xOo=')
          self.end_headers()
          self.close_connection = True

  with HTTPServer(('127.0.0.1', 9292), Upgrade) as server:
      Thread(target=server.handle_request, daemon=True).start()
      conn = HTTPConnection('127.0.0.1', 80, timeout=5)
      conn.request('GET', '/api/live/room', headers={
          'Host': 'routes.example.test', 'Connection': 'Upgrade', 'Upgrade': 'websocket',
          'Sec-WebSocket-Version': '13', 'Sec-WebSocket-Key': 'dGhlIHNhbXBsZSBub25jZQ=='
      })
      print(conn.getresponse().status)
      conn.close()
  PY
PYTHON

describe command(handshake) do
  its('stdout') { should eq "101\n" }
end
