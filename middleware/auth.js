const sesi = require('../utils/sesi');

module.exports = (req, res, next) => {
  // Header: Authorization: Bearer <token>
  const [tipe, token] = (req.headers.authorization || '').split(' ');

  if (tipe !== 'Bearer' || !sesi.has(token)) {
    return res.status(401).json({ message: 'Silakan login terlebih dahulu' });
  }

  next();
};
