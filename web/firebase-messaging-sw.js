importScripts('https://www.gstatic.com/firebasejs/10.13.2/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.13.2/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyAcup3ZOqpLV08KXC5NjdzcnKqmXNQ37nY',
  authDomain: 'novara-bank-e7f28.firebaseapp.com',
  projectId: 'novara-bank-e7f28',
  storageBucket: 'novara-bank-e7f28.firebasestorage.app',
  messagingSenderId: '950630381396',
  appId: '1:950630381396:web:94a5c5c1f2128233cbbac1',
  measurementId: 'G-PEDQ4J0M8B',
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  console.log('Novara background notification:', payload);

  const title = payload.notification?.title || 'Novara Bank';

  const options = {
    body: payload.notification?.body || 'You have a new notification.',
    icon: '/icons/Icon-192.png',
    data: payload.data || {},
  };

  self.registration.showNotification(title, options);
});