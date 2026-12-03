import axios from 'axios';

const authClient = axios.create({
  adapter: 'fetch',
  withCredentials: true,
});

export const authApi = {
  login: async (email, password) => {
    const response = await authClient.post('/api/auth/login', { email, password });
    return response.data;
  },

  register: async ({ nom, prenom, email, password, role }) => {
    const response = await authClient.post('/api/auth/register', {
      nom,
      prenom,
      email,
      password,
      role,
    });
    return response.data;
  },
};
