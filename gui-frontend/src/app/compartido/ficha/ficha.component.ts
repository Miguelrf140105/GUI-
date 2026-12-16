import { Component, Input, Output, EventEmitter, OnChanges } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { InventarioService } from '../../servicios/inventario/inventario.service';
import { InicioSesionService } from '../../servicios/usuarios/login/iniciar-sesion.service';
import { Row } from '../../models/shared.model';
import { localDate } from '../../models/inventario/registro-inventario.model';
@Component({
  selector: 'gui-ficha',
  templateUrl: './ficha.component.html',
  styles: [
    ':host { display: contents; } .valuation-panel { display: grid; gap: 16px; } .valuation-panel form, .valuation-panel fieldset { display: grid; gap: 12px; min-width: 0; }',
  ],
})
export class FichaComponent implements OnChanges {
  @Input() asset: Row = {};
  @Output() close = new EventEmitter<void>();
  @Output() photosChanged = new EventEmitter<void>();
  @Output() qr = new EventEmitter<Row>();
  tab = 'history';
  events: Row[] = [];
  specs: Row[] = [];
  busy = false;
  error = '';
  valuation: Row = {};
  policies: Row[] = [];
  valuationForm: Row = { unitPrice: null, accountingCategoryId: null, availableForUseDate: '' };
  cutoff = localDate();
  valuationBusy = false;
  valuationError = '';
  private generation = 0;
  constructor(private api: InventarioService, public auth: InicioSesionService) {}
  async ngOnChanges(): Promise<void> {
    const version = ++this.generation;
    this.busy = true;
    this.error = '';
    this.events = [];
    this.specs = [];
    try {
      const [events, specs, valuation, policies] = await Promise.all([
        firstValueFrom(this.api.historial(this.asset.id)),
        firstValueFrom(this.api.especificaciones(this.asset.id)),
        firstValueFrom(this.api.valoracion(this.asset.id, this.cutoff)),
        firstValueFrom(this.api.politicas()),
      ]);
      if (version === this.generation) {
        this.events = events;
        this.specs = specs;
        this.valuation = valuation;
        this.policies = policies;
        this.valuationForm = {
          unitPrice: valuation.unitPrice ?? null,
          accountingCategoryId: valuation.accountingCategoryId ?? null,
          availableForUseDate: valuation.availableForUseDate?.slice(0, 10) || '',
        };
      }
    } catch (error) {
      if (version === this.generation) this.error = (error as Error).message;
    } finally {
      if (version === this.generation) this.busy = false;
    }
  }
  /** El servidor calcula a fecha de corte; el navegador solo presenta los importes en PEN. */
  async calculate(): Promise<void> {
    if (!this.cutoff || this.valuationBusy) return;
    const assetId = this.asset.id;
    this.valuationBusy = true;
    this.valuationError = '';
    try {
      const result = await firstValueFrom(this.api.valoracion(assetId, this.cutoff));
      if (assetId === this.asset.id) this.valuation = result;
    } catch (error) {
      this.valuationError = (error as Error).message;
    } finally {
      this.valuationBusy = false;
    }
  }
  /** La primera valoración es inmutable. Solo puede completarse después una fecha de uso pendiente. */
  async saveValuation(): Promise<void> {
    const assetId = this.asset.id;
    this.valuationBusy = true;
    this.valuationError = '';
    try {
      await firstValueFrom(
        this.api.valorar(assetId, {
          ...this.valuationForm,
          availableForUseDate: this.valuationForm.availableForUseDate || null,
        })
      );
      const result = await firstValueFrom(this.api.valoracion(assetId, this.cutoff));
      if (assetId === this.asset.id) this.valuation = result;
    } catch (error) {
      this.valuationError = (error as Error).message;
    } finally {
      this.valuationBusy = false;
    }
  }
  get details(): any[][] {
    return [
      ['ID del activo', this.asset.id],
      ['Código patrimonial', this.asset.code],
      ['Número de serie', this.asset.serial],
      ['Tipo de producto', this.asset.family],
      ['Categoría', this.asset.category],
      ['Marca', this.asset.brand],
      ['Modelo', this.asset.model],
    ];
  }
}
