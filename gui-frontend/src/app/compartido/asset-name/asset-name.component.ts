import { Component, Input, Output, EventEmitter, OnInit, OnDestroy } from '@angular/core';
import { NgForm } from '@angular/forms';
import { firstValueFrom, forkJoin, Subject } from 'rxjs';
import { takeUntil } from 'rxjs/operators';
import { Row } from '../../models/shared.model';
import { createUuid } from '../../models/uuid';
import { InventarioService } from '../../servicios/inventario/inventario.service';
import { AplicacionService } from '../../servicios/compartido/aplicacion.service';
import { NotificationService } from '../notifications/notification.service';
import { locationPath } from '../ubicaciones.util';
import { residualProposal } from './residual-proposal';

/** Editor por unidad: nunca envía el código patrimonial ni altera referencias compartidas desde el cliente. */
@Component({
  selector: 'gui-asset-name',
  templateUrl: './asset-name.component.html',
  styleUrls: ['./asset-name.component.scss'],
})
export class AssetNameComponent implements OnInit, OnDestroy {
  @Input() asset: Row = {};
  @Input() canMove = false;
  @Output() saved = new EventEmitter<void>();
  @Output() cancel = new EventEmitter<void>();
  @Output() busyChange = new EventEmitter<boolean>();
  @Output() requestMovement = new EventEmitter<Row>();
  form: Row = {};
  original: Row = {};
  values: Record<string, string | number> = {};
  policies: Row[] = [];
  withValuation = false;
  loading = true;
  busy = false;
  error = '';
  private destroyed = false;
  private readonly destroy$ = new Subject<void>();
  private baseline = '';
  private retry = { body: '', key: createUuid() };
  constructor(
    private inventory: InventarioService,
    public app: AplicacionService,
    private notifications: NotificationService
  ) {}

  async ngOnInit(): Promise<void> {
    await this.load();
  }
  ngOnDestroy(): void {
    this.destroyed = true;
    this.destroy$.next();
    this.destroy$.complete();
  }

  /** Recarga explícita después de un conflicto: recupera versiones y descarta el borrador anterior. */
  async load(): Promise<void> {
    this.loading = true;
    this.error = '';
    try {
      const { row, policies } = await firstValueFrom(
        forkJoin({
          row: this.inventory.edicion(this.asset.id),
          policies: this.inventory.politicas(),
        }).pipe(takeUntil(this.destroy$))
      );
      if (this.destroyed) return;
      this.original = row;
      this.form = {
        ...row,
        unitPrice: row.unitPrice == null ? '' : String(row.unitPrice),
        residualValue: row.residualValue == null ? '' : String(row.residualValue),
        availableForUseDate: row.availableForUseDate || '',
        responsibleId: row.responsibleId ?? null,
        depreciable: row.depreciable ?? true,
        usefulLifeMonths: row.usefulLifeMonths ?? null,
        reason: '',
      };
      this.values = Object.fromEntries(
        (row.specifications || []).map((spec: Row) => [spec.id, spec.value])
      );
      this.policies = policies;
      this.withValuation = !!row.valuationConfigured;
      this.baseline = JSON.stringify(this.payload());
    } catch (error) {
      if (!this.destroyed) this.error = (error as Error).message;
    } finally {
      if (!this.destroyed) this.loading = false;
    }
  }

  get categories(): Row[] {
    return this.app.options('parameters').filter((item) => item.groupId === 1);
  }
  get families(): Row[] {
    return this.app.options('families').filter((item) => item.categoryId === this.form.categoryId);
  }
  get fields(): Row[] {
    const definitions = this.app.options('specifications');
    const fields = this.app
      .options('familySpecifications')
      .filter((item) => item.familyId === this.form.familyId)
      .map((item) => ({
        ...definitions.find((definition) => definition.id === item.specificationId),
        required: !!item.required,
      }));
    if (this.form.familyId === this.original.familyId) {
      for (const old of this.original.specifications || []) {
        if (!fields.some((field) => field.id === old.id))
          fields.push({
            ...old,
            ...definitions.find((definition) => definition.id === old.id),
            required: false,
          });
      }
    }
    return fields;
  }
  get finalState(): boolean {
    return ![10, 11].includes(this.original.stateId);
  }
  get currentLocation(): string {
    return (
      locationPath(this.original.locationId, this.app.options('locations')) ||
      'Fuera de la institución'
    );
  }
  get currentState(): string {
    return this.original.stateId === 10
      ? 'Operativo'
      : this.original.stateId === 11
      ? 'En mantenimiento'
      : this.asset.status || 'Salida confirmada';
  }
  /** Los cambios operativos se tramitan con las autorizaciones del módulo existente. */
  move(): void {
    if (!this.canMove || this.finalState || this.busy || this.loading) return;
    if (this.canSave) {
      this.notifications.show(
        'Guarda o cancela los cambios antes de solicitar un movimiento.',
        'warning'
      );
      return;
    }
    this.requestMovement.emit({
      ...this.asset,
      ...this.original,
      location: this.currentLocation,
      status: this.currentState,
    });
  }
  trackField(_index: number, field: Row): number {
    return field.id;
  }
  get canSave(): boolean {
    return (
      !this.loading &&
      !!this.form.expectedVersion &&
      this.baseline !== JSON.stringify(this.payload())
    );
  }
  categoryChanged(id: number): void {
    this.form.categoryId = id;
    if (!this.families.some((item) => item.id === this.form.familyId)) this.form.familyId = null;
  }
  familyChanged(id: number): void {
    this.form.familyId = id;
    this.notifications.show('Revisa las características del tipo seleccionado.', 'info');
  }
  policyChanged(id: number): void {
    this.form.accountingCategoryId = id;
    const policy = this.policies.find((item) => item.categoryId === id);
    if (!policy) return;
    this.form.depreciable = policy.depreciable;
    this.form.usefulLifeMonths = policy.usefulLifeMonths;
    // Es una propuesta editable; el servidor valida los importes y calcula la depreciación definitiva.
    this.form.residualValue = residualProposal(this.form.unitPrice, policy.residualPercent);
  }
  private decimal(value: unknown): string {
    return String(value ?? '')
      .trim()
      .replace(',', '.');
  }

  /** Proyección explícita: excluye código, QR, identidad y referencias del ingreso original. */
  private payload(): Row {
    return {
      name: String(this.form.name || '').trim(),
      brand: String(this.form.brand || '').trim(),
      model: String(this.form.model || '').trim(),
      serial: String(this.form.serial || '').trim(),
      familyId: this.form.familyId,
      locationId: this.original.locationId ?? null,
      responsibleId: this.form.responsibleId ?? null,
      stateId: this.original.stateId,
      acquisitionDate: this.form.acquisitionDate,
      specifications: this.fields
        .filter((field) => String(this.values[field.id] ?? '').trim() !== '')
        .map((field) => ({ id: field.id, value: String(this.values[field.id]).trim() }))
        .sort((a, b) => a.id - b.id),
      valuation: this.withValuation
        ? {
            accountingCategoryId: this.form.accountingCategoryId,
            unitPrice: this.decimal(this.form.unitPrice),
            residualValue: this.decimal(this.form.residualValue),
            depreciable: this.form.depreciable,
            usefulLifeMonths: this.form.depreciable ? this.form.usefulLifeMonths : null,
            availableForUseDate: this.form.availableForUseDate || null,
          }
        : null,
    };
  }

  async submit(editForm?: NgForm): Promise<void> {
    if (this.busy || !this.canSave) return;
    this.error = '';
    if (editForm?.invalid || !String(this.form.reason || '').trim()) {
      editForm?.control.markAllAsTouched();
      this.notifications.show('Completa los campos señalados y el motivo del cambio.', 'warning');
      return;
    }
    this.busy = true;
    this.busyChange.emit(true);
    try {
      const data = {
        ...this.payload(),
        reason: this.form.reason.trim(),
        expectedVersion: this.form.expectedVersion,
        expectedValuationVersion: this.form.expectedValuationVersion ?? null,
      };
      const body = JSON.stringify(data);
      if (this.retry.body !== body) this.retry = { body, key: createUuid() };
      await firstValueFrom(
        this.inventory
          .editar(this.asset.id, { ...data, editKey: this.retry.key })
          .pipe(takeUntil(this.destroy$))
      );
      if (!this.destroyed) this.saved.emit();
    } catch (error) {
      if (!this.destroyed) this.error = (error as Error).message;
    } finally {
      if (!this.destroyed) {
        this.busy = false;
        this.busyChange.emit(false);
      }
    }
  }
}
