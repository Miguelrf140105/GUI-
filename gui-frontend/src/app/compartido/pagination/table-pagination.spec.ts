import { TestBed } from '@angular/core/testing';
import { of } from 'rxjs';
import { SharedModule } from '../shared.module';
import { IngresoDetalleComponent } from '../ingreso-detalle/ingreso-detalle.component';
import { EgresoDetalleComponent } from '../egreso-detalle/egreso-detalle.component';
import { CatalogosService } from '../../servicios/compartido/catalogos.service';
import { InicioSesionService } from '../../servicios/usuarios/login/iniciar-sesion.service';

describe('Tablas de detalle con máximo diez filas', () => {
  const units = Array.from({ length: 23 }, (_, id) => ({
    id,
    code: 'ACT-' + id,
    name: 'Equipo ' + id,
  }));
  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [SharedModule],
      providers: [
        {
          provide: CatalogosService,
          useValue: {
            ingreso: () => of({ lines: units.slice(0, 12), units, documents: [] }),
            egreso: () => of({ units, documents: [] }),
          },
        },
        { provide: InicioSesionService, useValue: { can: () => false } },
      ],
    }).compileComponents();
  });
  it('pagina productos y unidades del ingreso de forma independiente sin recortar la respuesta', async () => {
    const fixture = TestBed.createComponent(IngresoDetalleComponent);
    const emitted = spyOn(fixture.componentInstance.loaded, 'emit');
    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();
    const tables = fixture.nativeElement.querySelectorAll('tbody');
    expect(tables[0].rows.length).toBe(10);
    expect(tables[1].rows.length).toBe(10);
    fixture.nativeElement
      .querySelector('[aria-label="Productos recibidos: página siguiente"]')
      .click();
    fixture.detectChanges();
    expect(tables[0].rows.length).toBe(2);
    expect(tables[1].rows.length).toBe(10);
    fixture.componentInstance.unitsPage = 2;
    fixture.detectChanges();
    expect(tables[1].rows.length).toBe(3);
    expect(tables[1].textContent).toContain('ACT-22');
    expect(fixture.componentInstance.detail?.units?.length).toBe(23);
    expect(emitted.calls.mostRecent().args[0]?.units?.length).toBe(23);
  });
  it('mantiene todas las unidades del egreso accesibles en páginas de diez', async () => {
    const fixture = TestBed.createComponent(EgresoDetalleComponent);
    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();
    const body = fixture.nativeElement.querySelector('tbody');
    expect(body.rows.length).toBe(10);
    fixture.nativeElement
      .querySelector('[aria-label="Unidades del egreso: página siguiente"]')
      .click();
    fixture.detectChanges();
    expect(body.rows.length).toBe(10);
    expect(body.textContent).toContain('ACT-10');
    fixture.componentInstance.unitsPage = 2;
    fixture.detectChanges();
    expect(body.rows.length).toBe(3);
    expect(body.textContent).toContain('ACT-22');
    expect(fixture.componentInstance.detail?.units.length).toBe(23);
    expect(
      fixture.nativeElement.querySelector('[aria-label="Unidades del egreso: página siguiente"]')
        .disabled
    ).toBeTrue();
  });
});
