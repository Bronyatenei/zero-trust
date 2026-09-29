import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE_URL = __ENV.BASE_URL || 'http://zero-trust-v2.201.24.125.118.nip.io';
const MAX_ID = Number(__ENV.MAX_ID || 2000000);

export const options = {
  scenarios: {
    mixed_users: {
      executor: 'ramping-vus',
      startVUs: 1,
      stages: [
        { duration: '20s', target: 5 },
        { duration: '60s', target: 10 },
        { duration: '20s', target: 0 },
      ],
      gracefulRampDown: '10s',
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.02'],
    http_req_duration: ['p(95)<1500'],
    checks: ['rate>0.98'],
  },
};

function randomId() {
  return 1 + Math.floor(Math.random() * MAX_ID);
}

export default function () {
  const selector = Math.random();
  let response;

  if (selector < 0.60) {
    response = http.get(`${BASE_URL}/api/products/${randomId()}`);
  } else if (selector < 0.80) {
    response = http.get(`${BASE_URL}/api/products?category=category-${Math.floor(Math.random() * 20)}&limit=20`);
  } else if (selector < 0.95) {
    response = http.post(`${BASE_URL}/api/events`, JSON.stringify({ client_id: `k6-${__VU}` }), {
      headers: { 'Content-Type': 'application/json' },
    });
  } else {
    response = http.get(`${BASE_URL}/api/report`);
  }

  check(response, {
    'HTTP status is successful': (r) => r.status >= 200 && r.status < 300,
  });
  sleep(0.2);
}
