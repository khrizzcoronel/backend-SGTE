import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';

const base = process.argv[2] ?? 'http://localhost:4200';
const password = 'SGTE-Demo-2026!';

async function request(path, { token, body, status = 200 } = {}) {
  const headers = {};
  if (token) headers.Authorization = `Bearer ${token}`;
  if (body && !(body instanceof FormData)) {
    headers['Content-Type'] = 'application/json';
    body = JSON.stringify(body);
  }
  const response = await fetch(new URL(path, base), {
    method: body ? 'POST' : 'GET',
    headers,
    body,
    signal: AbortSignal.timeout(15_000),
  });
  assert.equal(response.status, status, `${path}: HTTP ${response.status}`);
  return response;
}

async function login(nombreUsuario, rol) {
  const response = await request('/api/sistema/autenticacion/iniciar-sesion', {
    body: { nombreUsuario, contrasena: password },
  });
  const session = await response.json();
  assert.equal(session.rol, rol);
  assert.ok(session.token);
  return session;
}

function makePdf() {
  const objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 200] /Resources << >> >>',
  ];
  let pdf = '%PDF-1.4\n';
  const offsets = objects.map((object, index) => {
    const offset = pdf.length;
    pdf += `${index + 1} 0 obj\n${object}\nendobj\n`;
    return offset;
  });
  const xref = pdf.length;
  pdf += 'xref\n0 4\n0000000000 65535 f \n';
  for (const offset of offsets) pdf += `${String(offset).padStart(10, '0')} 00000 n \n`;
  return `${pdf}trailer\n<< /Size 4 /Root 1 0 R >>\nstartxref\n${xref}\n%%EOF\n`;
}

const student = await login('estudiante.demo', 'estudiante');
const coordinator = await login('coordinador.demo', 'coordinador');
const dean = await login('decano.demo', 'decano');
const validation = await request('/api/validation/usuario/DEMO000003');
assert.equal((await validation.json()).rol, 'estudiante');

const templates = await (await request(`/api/tramites/detalles/carrera/${student.idCarrera}`, {
  token: student.token,
})).json();
const template = templates.find((item) => item.nombrePlantilla === 'Constancia académica (DEMO)');
assert.ok(template?.estaActivo, 'Falta la plantilla de constancia académica');
const requirement = template.requisitosPlantilla.find((item) => item.esObligatorio);
assert.ok(requirement, 'Falta el requisito documental de la plantilla');

const runId = randomUUID();
const pdf = makePdf();

async function submit(scenario) {
  const details = `Prueba local de Compose ${runId} ${scenario}`;
  const data = new FormData();
  const payload = {
    idPlantilla: template.idPlantilla,
    detallesSolicitud: details,
    idsRequisitos: [requirement.idRequisito],
  };
  data.append('solicitud', new Blob([JSON.stringify(payload)], { type: 'application/json' }));
  data.append('archivos', new Blob([pdf], { type: 'application/pdf' }), `${runId}-${scenario}.pdf`);
  await request('/api/solicitudes/crear', { token: student.token, body: data, status: 201 });
  const requests = await (await request('/api/solicitudes/mis-solicitudes', { token: student.token })).json();
  const current = requests.find((item) => item.detallesSolicitud === details);
  assert.equal(current?.estadoActual, 'pendiente');
  return current;
}

async function decide(action, idSolicitud, token, status = 200) {
  await request(`/api/solicitudes/${action}`, {
    token,
    status,
    body: { idSolicitud, comentarios: 'Actuación ficticia de la prueba local' },
  });
}

async function assertState(id, expected, historyCount) {
  const detail = await (await request(`/api/solicitudes/${id}/detalle`, { token: student.token })).json();
  assert.equal(detail.estadoActual, expected);
  assert.equal(detail.historial.length, historyCount);
}

const approval = await submit('aprobacion');
const blobUrl = approval.documentos[0]?.rutaArchivo;
assert.ok(blobUrl?.startsWith('/devstoreaccount1/archivos-sgra/'), 'La URL de Blob debe abrirse en el portal');
const download = await request(blobUrl);
assert.equal(await download.text(), pdf, 'El PDF descargado difiere del enviado');
await decide('aprobar', approval.idSolicitud, coordinator.token);
await assertState(approval.idSolicitud, 'en_proceso', 1);
await decide('aprobar', approval.idSolicitud, dean.token);
await assertState(approval.idSolicitud, 'finalizado', 2);
await decide('aprobar', approval.idSolicitud, dean.token, 400);

const rejection = await submit('rechazo');
await decide('rechazar', rejection.idSolicitud, coordinator.token);
await assertState(rejection.idSolicitud, 'rechazado', 1);
await decide('aprobar', rejection.idSolicitud, coordinator.token, 400);

console.log('OK: inicio de sesión, validación auxiliar, PDF, aprobación, rechazo e historial.');
