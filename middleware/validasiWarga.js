module.exports = (req, res, next) => {
  const { no_kk, nama } = req.body || {};

  if (!no_kk || !nama) {
    return res.status(400).json({
      message: 'No KK dan nama warga wajib diisi',
    });
  }

  next();
};