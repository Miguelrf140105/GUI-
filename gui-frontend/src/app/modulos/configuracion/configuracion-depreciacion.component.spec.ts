import { TestBed } from '@angular/core/testing';
import { NO_ERRORS_SCHEMA } from '@angular/core';
import { CommonModule } from '@angular/common';
import { of } from 'rxjs';
import { ConfiguracionComponent } from './configuracion.component';
import { InventarioService } from '../../servicios/inventario/inventario.service';

describe('Políticas contables de solo consulta', () => {
  it('muestra reglas vigentes sin ofrecer creación ni edición', async () => {
    const api = {
      cuentasContables: jasmine.createSpy('cuentasContables').and.returnValue(
        of({
          page: 0,
          size: 10,
          hasMore: true,
          rows: [
            {
              categoryId: 5,
              policyConfigured: true,
              kind: 'ACTIVO',
              name: 'Cómputo',
              accountCode: '336111',
              depreciable: true,
              usefulLifeMonths: 48,
              annualRate: 25,
              residualPercent: 0,
            },
            {
              categoryId: 1,
              policyConfigured: true,
              kind: 'ACTIVO',
              name: 'Terrenos',
              accountCode: '331111',
              depreciable: false,
              usefulLifeMonths: null,
              annualRate: null,
              residualPercent: 0,
            },
            {
              accountCode: '334111',
              name: 'Vehículos',
              kind: 'ACTIVO',
              policyConfigured: false,
              annualRate: null,
            },
          ],
        })
      ),
    };
    await TestBed.configureTestingModule({
      imports: [CommonModule],
      declarations: [ConfiguracionComponent],
      schemas: [NO_ERRORS_SCHEMA],
      providers: [{ provide: InventarioService, useValue: api }],
    }).compileComponents();
    const fixture = TestBed.createComponent(ConfiguracionComponent);
    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();
    const panel = fixture.nativeElement.querySelector('.accounting-panel');
    expect(panel.querySelector('form, input, select, textarea')).toBeNull();
    expect(panel.textContent).toContain('48 meses');
    expect(panel.textContent).toContain('25%');
    expect(panel.textContent).toContain('No depreciable');
    expect(panel.textContent).toContain('Pendiente de sustento');
    expect(panel.textContent).toContain('Sin definir');
    expect(panel.textContent).not.toContain('Guardar política');
    await fixture.componentInstance.load();
    expect(api.cuentasContables).toHaveBeenCalledTimes(2);
    await fixture.componentInstance.load(1);
    expect(api.cuentasContables).toHaveBeenCalledWith(1);
  });
});
