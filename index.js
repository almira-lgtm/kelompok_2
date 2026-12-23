const wargaNoKk = '3201010101010001';
const updatedData = {
  nama: 'Pak Budi Santoso'
};

async function main() {
  // Login dulu untuk dapat token
  const login = await fetch('http://localhost:3000/login', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ username: 'almira', password: '123' })
  });
  const { token } = await login.json();

  const response = await fetch(`http://localhost:3000/warga/${wargaNoKk}`, {
    method: 'PUT',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${token}`
    },
    body: JSON.stringify(updatedData)
  });
  console.log(await response.json());
}

main().catch(error => console.error('Error:', error));
