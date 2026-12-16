import { BehaviorSubject, of, Subject } from 'rxjs';
import { MapaEdificioComponent } from './mapa-edificio.component';
import { Page, Session } from '../../../models/shared.model';
import { BuildingPlan } from './mapa.model';

describe('Navegación segura del mapa', () => {
  let component: MapaEdificioComponent;
  let user: BehaviorSubject<Session | null>;
  let request: jasmine.Spy;
  const session = (permissions: number[]): Session => ({
    id: 7,
    name: 'Prueba',
    username: 'prueba',
    permissions,
  });
  beforeEach(() => {
    user = new BehaviorSubject<Session | null>(session([501, 301]));
    const plan: BuildingPlan = {
      version: 1,
      siteCode: 'SC',
      floors: Array.from({ length: 8 }, (_, i) => ({
        number: i + 1,
        locationCode: `SC-P0${i + 1}`,
        slabs: [],
        voids: [],
        rooms: [
          {
            key: 'A',
            label: 'Ambiente',
            kind: 'classroom',
            locationCode: `SC-P0${i + 1}-A`,
            x: 0,
            z: 0,
            width: 3,
            depth: 3,
            furniture: [],
          },
        ],
      })),
    };
    request = jasmine
      .createSpy()
      .and.returnValue(of({ rows: [], page: 0, size: 10, hasMore: false }));
    component = new MapaEdificioComponent(
      { plan: () => of(plan), equipos: request } as any,
      {
        arbolUbicaciones: () => of([{ id: 987, code: 'SC-P01-A', name: 'Ambiente', stateId: 1 }]),
      } as any,
      { usuario$: user, can: (id: number) => !!user.value?.permissions.includes(id) } as any,
      { refresh$: new BehaviorSubject(0) } as any,
      { show: () => null } as any
    );
    component.ngOnInit();
  });
  afterEach(() => component.ngOnDestroy());
  it('consulta el ID autorizado y no consulta inventario sin permiso', () => {
    component.selectFloor(1);
    component.selectRoom('A');
    expect(request).toHaveBeenCalledWith(987, 0);
    request.calls.reset();
    user.next(session([501]));
    component.selectFloor(1);
    component.selectRoom('A');
    expect(request).not.toHaveBeenCalled();
  });
  it('cancela una lectura al salir del ambiente y evita datos tardíos', () => {
    const late = new Subject<Page>();
    request.and.returnValue(late);
    component.selectFloor(1);
    component.selectRoom('A');
    component.selectFloor(null);
    late.next({ rows: [{ id: 1 }], page: 0, size: 10, hasMore: true });
    expect(component.assets).toEqual([]);
    expect(component.hasMore).toBeFalse();
  });
  it('limpia equipos y ficha al cerrar sesión', () => {
    component.selectFloor(1);
    component.selectRoom('A');
    component.asset = { id: 1 };
    component.assets = [{ id: 1 }];
    user.next(null);
    expect(component.asset).toBeNull();
    expect(component.assets).toEqual([]);
    expect(component.floors).toEqual([]);
  });
});
