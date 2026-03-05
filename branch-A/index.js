const express = require('express');
const app = express();
const port = process.env.PORT || 8080;

app.get('/', (req, res) => res.send('Test App — Branch A (clean)'));

app.listen(port, () => console.log(`Test App branch-A listening on ${port}`));
