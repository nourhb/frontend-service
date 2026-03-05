const express = require('express');
const _ = require('lodash');
const app = express();
const port = process.env.PORT || 8080;

app.get('/', (req, res) => {
  // Intentionally use lodash older API to represent vulnerable behavior
  const arr = [1,2,3];
  res.send('Test App — Branch B (vulnerable) length=' + _.size(arr));
});

app.listen(port, () => console.log(`Test App branch-B listening on ${port}`));
