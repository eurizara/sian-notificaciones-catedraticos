/**
 * Reglas de Storage: quién puede adjuntar (RF-MSG-07, 2.0.15).
 *
 * Hasta la 2.0.15 no tenían pruebas, y miraban el rol global: quien da clases
 * en su sede principal y coordina otra no podía adjuntar nada.
 */

import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  type RulesTestEnvironment,
} from '@firebase/rules-unit-testing';
import { deleteObject, getBytes, ref, uploadBytes } from 'firebase/storage';

let entorno: RulesTestEnvironment;
let n = 0;

beforeAll(async () => {
  entorno = await initializeTestEnvironment({
    projectId: 'demo-sian',
    storage: { rules: readFileSync(join(__dirname, '../../../storage.rules'), 'utf8') },
  });
});

afterAll(async () => {
  await entorno.cleanup();
});

const como = (token: Record<string, unknown>) => entorno.authenticatedContext('u', { activo: true, ...token }).storage();

const subir = (s: ReturnType<typeof como>, contentType = 'image/png', bytes = 10) =>
  uploadBytes(ref(s, `mensajes/m-${++n}/archivo`), new Uint8Array(bytes), { contentType });

describe('adjuntos de un aviso', () => {
  it('sube quien emite, en su sede principal o en otra', async () => {
    await assertSucceeds(subir(como({ rol: 'COORDINADOR', sedes: { bdm: 'COORDINADOR' } })));
    await assertSucceeds(subir(como({ rol: 'CATEDRATICO', sedes: { bdm: 'CATEDRATICO', 'villa-nueva': 'COORDINADOR' } })));
  });

  it('sube quien coordina una facultad, aunque en la sede sea catedrático (RF-FAC-06)', async () => {
    await assertSucceeds(subir(como({ rol: 'CATEDRATICO', sedes: { bdm: 'CATEDRATICO' }, coordinaFacultad: true })));
  });

  it('un token de antes de la 2.0, sin sedes, sigue valiendo con su rol', async () => {
    await assertSucceeds(subir(como({ rol: 'ADMINISTRADORA' })));
    await assertFails(subir(como({ rol: 'CATEDRATICO' })));
  });

  it('no sube quien no emite en ninguna, ni una cuenta desactivada', async () => {
    await assertFails(subir(como({ rol: 'CATEDRATICO', sedes: { bdm: 'CATEDRATICO', 'villa-nueva': 'AUDITOR' } })));
    await assertFails(subir(como({ rol: 'COORDINADOR', sedes: { bdm: 'COORDINADOR' }, activo: false })));
  });

  it('solo imagen o audio; y lo subido no se borra', async () => {
    const s = como({ rol: 'COORDINADOR', sedes: { bdm: 'COORDINADOR' } });
    await assertFails(subir(s, 'application/pdf'));
    const r = ref(s, 'mensajes/m-fijo/archivo');
    await uploadBytes(r, new Uint8Array(5), { contentType: 'image/png' });
    await assertSucceeds(getBytes(r));
    await assertFails(deleteObject(r));
  });
});
