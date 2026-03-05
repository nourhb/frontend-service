/**
 * DevSecOps PaaS minimal test application.
 * GET / returns a fixed message for end-to-end pipeline validation.
 */
const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;

app.get('/', (req, res) => {
  res.type('text/plain').send('DevSecOps PaaS test app running');
});

app.get('/health', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

let server;
if (require.main === module) {
  server = app.listen(PORT, () => {
    console.log(`Test app listening on port ${PORT}`);
  });
}

module.exports = { app, server };
