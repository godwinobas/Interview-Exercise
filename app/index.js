import express from "express";

const app = express();
const port = process.env.PORT || 3000;

app.get("/", (req, res) => {
  res.json({
    message: "Automate all the things!",
    timestamp: Math.floor(Date.now() / 1000),
     datetime: new Date().toISOString()
  });
});

app.listen(port, () => console.log(`Server running on port ${port}`));
