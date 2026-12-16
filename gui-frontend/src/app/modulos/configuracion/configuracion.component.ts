import { Component, OnInit, OnDestroy } from '@angular/core';
import { firstValueFrom, Subject } from 'rxjs';
import { takeUntil } from 'rxjs/operators';
import { InventarioService } from '../../servicios/inventario/inventario.service';
import { Row } from '../../models/shared.model';

/** Consulta de políticas mantenidas mediante cambios versionados del proyecto. */
@Component({
  selector: 'app-configuracion',
  templateUrl: './configuracion.component.html',
  styleUrls: ['./configuracion.component.scss'],
})
export class ConfiguracionComponent implements OnInit, OnDestroy {
  accounts: Row[] = [];
  accountPage = 0;
  hasMore = false;
  get hasReferenceRate(): boolean {
    return this.accounts.some((account) => account.rateReferenceOnly);
  }
  error = '';
  loading = false;
  private destroyed = false;
  private readonly destroy$ = new Subject<void>();
  constructor(private inventory: InventarioService) {}
  ngOnInit(): void {
    void this.load();
  }
  ngOnDestroy(): void {
    this.destroyed = true;
    this.destroy$.next();
    this.destroy$.complete();
  }
  async load(page = 0): Promise<void> {
    if (this.loading) return;
    this.loading = true;
    this.error = '';
    try {
      const result = await firstValueFrom(
        this.inventory.cuentasContables(page).pipe(takeUntil(this.destroy$))
      );
      if (!this.destroyed) {
        this.accounts = result.rows;
        this.accountPage = result.page;
        this.hasMore = result.hasMore;
      }
    } catch (error) {
      if (!this.destroyed) this.error = (error as Error).message;
    } finally {
      if (!this.destroyed) this.loading = false;
    }
  }
}
