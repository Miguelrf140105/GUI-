import { of, throwError, Subject } from 'rxjs';
import { TestBed } from '@angular/core/testing';
import { NoopAnimationsModule } from '@angular/platform-browser/animations';
import { AssetNameComponent } from './asset-name.component';
import { SharedModule } from '../shared.module';
import { InventarioService } from '../../servicios/inventario/inventario.service';
import { AplicacionService } from '../../servicios/compartido/aplicacion.service';

const original = {
  id: 2,
  code: 'MIC-000024',
  token: 'qr',
  expectedVersion: '0000000000001234',
  expectedValuationVersion: '0000000000005678',
  name: 'Equipo original',
  brand: 'Marca',
  model: 'M1',
  serial: 'S1',
  categoryId: 101,
  familyId: 1,
  locationId: 1,
  responsibleId: null,
  stateId: 10,
  acquisitionDate: '2026-10-01',
  valuationConfigured: true,
  accountingCategoryId: 5,
  unitPrice: 1200,
  residualValue: 0,
  depreciable: true,
  usefulLifeMonths: 48,
  availableForUseDate: '2026-11-01',
  specifications: [{ id: 2, name: 'Memoria RAM', value: '8', unit: 'GB' }],
};
const catalogs: Record<string, any[]> = {
  parameters: [{ id: 101, groupId: 1, name: 'Cómputo' }],
  families: [{ id: 1, categoryId: 101, name: 'Laptop' }],
  locations: [{ id: 1, name: 'Sede', parentId: null }],
  people: [],
  specifications: [{ id: 2, name: 'Memoria RAM', dataType: 2, unit: 'GB' }],
  familySpecifications: [{ familyId: 1, specificationId: 2, required: false }],
};
function setup() {
  const api = jasmine.createSpyObj('inventario', ['edicion', 'editar', 'politicas']);
  api.edicion.and.returnValue(of(original));
  api.editar.and.returnValue(of(undefined));
  api.politicas.and.returnValue(
    of([
      {
        categoryId: 5,
        name: 'Cómputo',
        usefulLifeMonths: 48,
        depreciable: true,
        residualPercent: 0,
      },
    ])
  );
  const app: any = { options: (key: string) => catalogs[key] || [] };
  const notices: any = { show: jasmine.createSpy('show') };
  return { api, app, notices };
}

describe('Edición completa por equipo', () => {
  it('preserva la ubicación y estado aunque se altere el formulario', async () => {
    const { api, app, notices } = setup();
    const c = new AssetNameComponent(api, app, notices);
    c.asset = { ...original };
    await c.ngOnInit();
    c.form.locationId = 99;
    c.form.stateId = 28;
    c.form.name = 'Corrección';
    c.form.reason = 'Verificado';
    await c.submit();
    expect(api.editar.calls.mostRecent().args[1]).toEqual(
      jasmine.objectContaining({ locationId: 1, stateId: 10 })
    );
  });
  it('abre el flujo existente de movimiento solo con permiso y sin cambios pendientes', async () => {
    const { api, app, notices } = setup();
    const c = new AssetNameComponent(api, app, notices);
    c.asset = { ...original };
    await c.ngOnInit();
    spyOn(c.requestMovement, 'emit');
    c.move();
    expect(c.requestMovement.emit).not.toHaveBeenCalled();
    c.canMove = true;
    c.move();
    expect(c.requestMovement.emit).toHaveBeenCalledTimes(1);
    c.form.name = 'Cambios pendientes';
    c.move();
    expect(c.requestMovement.emit).toHaveBeenCalledTimes(1);
    expect(notices.show).toHaveBeenCalled();
  });
  it('cancela las consultas pendientes al cerrar el editor', async () => {
    const { api, app, notices } = setup();
    const row = new Subject<any>();
    const policies = new Subject<any>();
    api.edicion.and.returnValue(row);
    api.politicas.and.returnValue(policies);
    const c = new AssetNameComponent(api, app, notices);
    c.asset = { ...original };
    const pending = c.ngOnInit();
    expect(row.observers.length).toBe(1);
    expect(policies.observers.length).toBe(1);
    c.ngOnDestroy();
    await pending;
    expect(row.observers.length).toBe(0);
    expect(policies.observers.length).toBe(0);
    expect(c.form).toEqual({});
    expect(notices.show).not.toHaveBeenCalled();
  });
  it('envía las características y datos editados sin aceptar código ni QR', async () => {
    const { api, app, notices } = setup();
    const c = new AssetNameComponent(api, app, notices);
    c.asset = { ...original };
    await c.ngOnInit();
    c.form.brand = 'Nueva marca';
    c.form.serial = 'S2';
    c.values[2] = 16;
    c.form.unitPrice = '1500,25';
    c.form.residualValue = '100,00';
    c.form.reason = 'Corrección de ficha';
    await c.submit();
    const body = api.editar.calls.mostRecent().args[1];
    expect(body).toEqual(
      jasmine.objectContaining({
        brand: 'Nueva marca',
        serial: 'S2',
        expectedVersion: original.expectedVersion,
        specifications: [{ id: 2, value: '16' }],
        valuation: jasmine.objectContaining({ unitPrice: '1500.25', residualValue: '100.00' }),
      })
    );
    expect(body.code).toBeUndefined();
    expect(body.token).toBeUndefined();
    expect(body.id).toBeUndefined();
    expect(original.brand).toBe('Marca');
    expect(c.asset.code).toBe('MIC-000024');
  });
  it('no envía una ficha sin cambios ni sin motivo', async () => {
    const { api, app, notices } = setup();
    const c = new AssetNameComponent(api, app, notices);
    c.asset = { ...original };
    await c.ngOnInit();
    await c.submit();
    expect(c.canSave).toBeFalse();
    c.form.model = 'M2';
    await c.submit();
    expect(api.editar).not.toHaveBeenCalled();
    expect(notices.show).toHaveBeenCalled();
  });
  it('conserva el borrador y la clave en un reintento idéntico', async () => {
    const { api, app, notices } = setup();
    api.editar.and.returnValue(throwError(() => new Error('Los datos cambiaron en otra sesión.')));
    const c = new AssetNameComponent(api, app, notices);
    c.asset = { ...original };
    await c.ngOnInit();
    c.form.name = 'Nombre nuevo';
    c.form.reason = 'Corrección';
    await c.submit();
    const key = api.editar.calls.mostRecent().args[1].editKey;
    await c.submit();
    expect(api.editar.calls.mostRecent().args[1].editKey).toBe(key);
    expect(c.error).toContain('otra sesión');
    expect(c.form.name).toBe('Nombre nuevo');
    expect(c.busy).toBeFalse();
    c.form.name = 'Otra corrección';
    await c.submit();
    expect(api.editar.calls.mostRecent().args[1].editKey).not.toBe(key);
  });
  it('conserva el cero de una característica numérica', async () => {
    const { api, app, notices } = setup();
    const c = new AssetNameComponent(api, app, notices);
    c.asset = { ...original };
    await c.ngOnInit();
    c.values[2] = 0;
    c.form.reason = 'Corrección';
    await c.submit();
    expect(api.editar.calls.mostRecent().args[1].specifications).toEqual([{ id: 2, value: '0' }]);
  });
  it('mantiene estables los controles de características mientras se escribe', async () => {
    const { api, app } = setup();
    await TestBed.configureTestingModule({
      imports: [SharedModule, NoopAnimationsModule],
      providers: [
        { provide: InventarioService, useValue: api },
        { provide: AplicacionService, useValue: app },
      ],
    }).compileComponents();
    const fixture = TestBed.createComponent(AssetNameComponent);
    fixture.componentInstance.asset = { ...original };
    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();
    await fixture.whenStable();
    const input = fixture.nativeElement.querySelector('input[name="spec-2"]') as HTMLInputElement;
    expect(input).not.toBeNull();
    input.value = '16';
    input.dispatchEvent(new Event('input'));
    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();
    expect(fixture.nativeElement.querySelector('input[name="spec-2"]')).toBe(input);
    expect(fixture.nativeElement.querySelector('input[name="code"]')).toBeNull();
    expect(fixture.nativeElement.textContent).toContain('Guardar');
    expect(String(fixture.componentInstance.values[2])).toBe('16');
  });
});
