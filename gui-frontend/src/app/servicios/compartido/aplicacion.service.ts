import { Injectable } from '@angular/core';
import { BehaviorSubject, firstValueFrom } from 'rxjs';
import { CatalogosService } from './catalogos.service';
import { Lookups } from '../../models/shared.model';
import { NotificationService } from '../../compartido/notifications/notification.service';
@Injectable({ providedIn: 'root' })
export class AplicacionService {
  lookups: Lookups = {};
  readonly refresh$ = new BehaviorSubject(0);
  private noticeMessage = '';
  private errorMessage = '';
  private noticeId: number | null = null;
  private errorId: number | null = null;
  private catalogVersion = 0;
  constructor(private catalogos: CatalogosService, private notifications: NotificationService) {}
  get notice(): string {
    return this.noticeMessage;
  }
  set notice(value: string) {
    this.noticeMessage = value;
    if (this.noticeId !== null) this.notifications.dismiss(this.noticeId);
    this.noticeId = value ? this.notifications.show(value, 'success') : null;
  }
  get error(): string {
    return this.errorMessage;
  }
  set error(value: string) {
    this.errorMessage = value;
    if (this.errorId !== null) this.notifications.dismiss(this.errorId);
    this.errorId = value ? this.notifications.show(value, 'error') : null;
  }
  async cargar(): Promise<void> {
    // Retirar los catálogos anteriores antes de cargar los permitidos a la sesión actual.
    this.limpiarCatalogos();
    const version = this.catalogVersion;
    const lookups = await firstValueFrom(this.catalogos.lookups());
    if (version === this.catalogVersion) this.lookups = lookups;
  }
  limpiarCatalogos(): void {
    this.catalogVersion++;
    this.lookups = {};
  }
  options(key: string): any[] {
    return this.lookups[key] || [];
  }
  async refresh(message = 'Listo, los cambios se guardaron.'): Promise<void> {
    await this.cargar();
    this.refresh$.next(this.refresh$.value + 1);
    this.notice = message;
  }
}
