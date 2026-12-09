const wargaNoKk = '3201010101010001'; 
const updatedData = {
  nama: 'Pak Budi Santoso'
};

fetch(`http://localhost:3000/warga/${wargaNoKk}`, {
  method: 'PUT',
  headers: {
    'Content-Type': 'application/json'
  },
  body: JSON.stringify(updatedData)
})
  .then(response => response.json())
  .then(data => console.log(data))
  .catch(error => console.error('Error:', error));
