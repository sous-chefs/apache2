# frozen_string_literal: true

control 'access-controls' do
  describe http('http://127.0.0.1/private.html') do
    its('status') { should eq 401 }
    its('headers.X-Content-Type-Options') { should eq 'nosniff' }
  end

  describe http('http://127.0.0.1/private.html', auth: { user: 'demo', pass: 'example-only' }) do
    its('status') { should eq 200 }
    its('headers.Content-Security-Policy') { should eq "default-src 'self'; object-src 'none'" }
    its('body') { should match(/Apache policy fixture/) }
  end

  describe http('http://127.0.0.1/denied.html') do
    its('status') { should eq 403 }
  end

  describe http('http://127.0.0.1/public.html') do
    its('headers.Content-Security-Policy') { should be_nil }
    its('status') { should eq 200 }
  end
end
