const mysql = require('mysql');

const connection = mysql.createConnection({
  host: 'localhost',
  user: 'root', //sesuaikan dengan username mysql masing-masing
  password: '', //sesuaikan dengan password mysql masing-masing
  database: 'kas_rt',
  dateStrings: true, // kolom date tampil '2026-11-02', bukan format ISO dengan jam
});

connection.connect((err) => {
  if (err) {
    console.error('Error connecting to MySQL database:', err);
  } else {
    console.log('Connected to MySQL database');
  }
});

module.exports = connection;
