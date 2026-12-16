import { TestBed } from '@angular/core/testing';
import { NO_ERRORS_SCHEMA } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { of } from 'rxjs';
import { FichaComponent } from './ficha.component';
import { InventarioService } from '../../servicios/inventario/inventario.service';
import { InicioSesionService } from '../../servicios/usuarios/login/iniciar-sesion.service';

/** La ficha muestra el cálculo del servidor y distingue un precio cero de uno desconocido. */
describe('Valoración en la ficha del activo', () => {
  async function render(valuation: any) {
    const api = {
      historial: () => of([]),
      especificaciones: () => of([]),
      politicas: () => of([]),
      valoracion: jasmine.createSpy('valoracion').and.returnValue(of(valuation)),
      valorar: jasmine.createSpy('valorar').and.returnValue(of(undefined)),
    };
    await TestBed.configureTestingModule({
      imports: [CommonModule, FormsModule],
      declarations: [FichaComponent],
      schemas: [NO_ERRORS_SCHEMA],
      providers: [
        { provide: InventarioService, useValue: api },
        { provide: InicioSesionService, useValue: { can: () => true } },
      ],
    }).compileComponents();
    const fixture = TestBed.createComponent(FichaComponent);
    const component = fixture.componentInstance;
    component.asset = { id: 10, code: 'LAP-10', stateId: 10 };
    component.tab = 'valuation';
    await component.ngOnChanges();
    fixture.detectChanges();
    await fixture.whenStable();
    return { fixture, component, api };
  }
  it('presenta cero explícito y consulta otra fecha de corte', async () => {
    const { fixture, component, api } = await render({
      configured: true,
      unitPrice: 0,
      residualValue: 0,
      depreciable: true,
      usefulLifeMonths: 48,
      annualDepreciation: 0,
      accumulatedDepreciation: 0,
      carryingAmount: 0,
      availableForUseDate: '2026-11-06',
      cutoffDate: '2026-12-31',
    });
    expect(fixture.nativeElement.textContent).toContain('S/ 0.00');
    expect(fixture.nativeElement.textContent).not.toContain('Sin valoración registrada');
    component.cutoff = '2026-12-31';
    await component.calculate();
    expect(api.valoracion).toHaveBeenCalledWith(10, '2026-12-31');
  });
  it('registra la valoración histórica sin inventar fecha de uso', async () => {
    const { fixture, component, api } = await render({ configured: false });
    expect(fixture.nativeElement.textContent).toContain('Sin valoración registrada');
    component.valuationForm = { unitPrice: 1000, accountingCategoryId: 5, availableForUseDate: '' };
    await component.saveValuation();
    expect(api.valorar).toHaveBeenCalledWith(10, {
      unitPrice: 1000,
      accountingCategoryId: 5,
      availableForUseDate: null,
    });
  });
});
