// Vizitatori simulati pe paginile publice, prin Traefik, ca in realitate (scripts/load-test.sh).
import http from "k6/http";
import { check } from "k6";

export const options = {
  stages: [
    { duration: "30s", target: 40 },
    { duration: "3m", target: 40 },
    { duration: "15s", target: 0 },
  ],
  // Testul pica daca platforma nu tine: sub 1% erori si p95 sub 1.2 s, ca in alerte.
  thresholds: {
    http_req_failed: ["rate<0.01"],
    http_req_duration: ["p(95)<1200"],
  },
};

const PAGES = ["/", "/servicii", "/pagini/contact", "/legal/cookies"];

export default function () {
  const page = PAGES[Math.floor(Math.random() * PAGES.length)];
  const res = http.get(`http://traefik.kube-system.svc${page}`, {
    headers: { Host: "glyese.localhost" },
    tags: { page },
  });
  check(res, { "raspuns 200": (r) => r.status === 200 });
}
