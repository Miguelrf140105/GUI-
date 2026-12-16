import { Subject } from 'rxjs';
import { AplicacionService } from './aplicacion.service';

describe('Catálogos de la sesión', () => {
  it('retira los datos anteriores aunque la nueva carga falle', async () => {
    const source = new Subject<any>();
    const api: any = { lookups: () => source };
    const app = new AplicacionService(api, {} as any);
    app.lookups = { roles: [{ id: 1, name: 'Administrador' }] };
    const pending = app.cargar().catch(() => undefined);
    expect(app.options('roles')).toEqual([]);
    source.error(new Error('Fallo de carga'));
    await pending;
    expect(app.options('roles')).toEqual([]);
  });
  it('ignora respuestas de catálogos de una sesión que ya terminó', async () => {
    const source = new Subject<any>();
    const api: any = { lookups: () => source };
    const app = new AplicacionService(api, {} as any);
    const pending = app.cargar();
    app.limpiarCatalogos();
    source.next({ roles: [{ id: 1 }] });
    source.complete();
    await pending;
    expect(app.lookups).toEqual({});
  });
});
