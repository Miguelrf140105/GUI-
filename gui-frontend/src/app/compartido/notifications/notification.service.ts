import { Injectable, NgZone } from '@angular/core';
import { BehaviorSubject } from 'rxjs';

export type NotificationTone = 'success' | 'info' | 'warning' | 'error';
export interface Notification {
  id: number;
  message: string;
  tone: NotificationTone;
}

/** Traduce fallos técnicos sin ocultar las indicaciones útiles de validación del negocio. */
export function friendlyMessage(value: string): string {
  const message = value.trim();
  if (
    /Content-Type|SQLServer|SQLException|Jdbc|\bEXEC\b|\.sp_|GUI_BP|GUI_BF|stack\s?trace|NullPointerException|nvarchar|stored procedure/i.test(
      message
    )
  )
    return 'No pudimos completar esta acción. Inténtalo de nuevo.';
  if (/^Permiso insuficiente\.?$/i.test(message)) return 'No tienes acceso a esta acción.';
  if (/^Registro guardado correctamente\.?$/i.test(message))
    return 'Listo, los cambios se guardaron.';
  if (/^Política guardada\./i.test(message)) return 'La categoría contable se actualizó.';
  return message;
}

/** Cada aviso tiene su propio plazo: ninguno permanece visible más de cinco segundos. */
@Injectable({ providedIn: 'root' })
export class NotificationService {
  private sequence = 0;
  private readonly state = new BehaviorSubject<Notification[]>([]);
  private readonly timers = new Map<number, ReturnType<typeof setTimeout>>();
  readonly messages$ = this.state.asObservable();
  constructor(private zone: NgZone) {}

  show(value: string, tone: NotificationTone = 'info'): number | null {
    const message = friendlyMessage(value || '');
    if (!message) return null;
    const duplicate = this.state.value.find((item) => item.message === message);
    // Repetir un aviso no extiende su vida ni produce una pila de copias iguales.
    if (duplicate) {
      if (tone === 'error' && duplicate.tone !== 'error') {
        this.state.next(
          this.state.value.map((item) => (item.id === duplicate.id ? { ...item, tone } : item))
        );
      }
      return duplicate.id;
    }
    const id = ++this.sequence;
    if (this.state.value.length >= 4) this.dismiss(this.state.value[0].id);
    this.state.next([...this.state.value, { id, message, tone }]);
    const timer = this.zone.runOutsideAngular(() =>
      setTimeout(() => this.zone.run(() => this.dismiss(id)), 5000)
    );
    this.timers.set(id, timer);
    return id;
  }

  dismiss(id: number): void {
    const timer = this.timers.get(id);
    if (timer !== undefined) clearTimeout(timer);
    this.timers.delete(id);
    this.state.next(this.state.value.filter((item) => item.id !== id));
  }
}
