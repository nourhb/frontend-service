/**
 * Basic tests for the test app (run in CI: npm test).
 */
const { app } = require('./app');
const http = require('http');

function assert(condition, message) {
  if (!condition) throw new Error(message || 'Assertion failed');
}

const server = app.listen(0, () => {
  const port = server.address().port;
  const req = http.get(`http://127.0.0.1:${port}/`, (res) => {
    let data = '';
    res.on('data', (c) => (data += c));
    res.on('end', () => {
      try {
        assert(res.statusCode === 200, `Expected 200, got ${res.statusCode}`);
        assert(
          data.includes('DevSecOps PaaS test app running'),
          `Expected message in body, got: ${data}`
        );
        console.log('Tests passed.');
        server.close();
        process.exit(0);
      } catch (e) {
        console.error(e.message);
        server.close();
        process.exit(1);
      }
    });
  });
  req.on('error', (e) => {
    console.error(e);
    server.close();
    process.exit(1);
  });
});
