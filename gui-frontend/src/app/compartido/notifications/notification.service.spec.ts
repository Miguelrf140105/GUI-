import { TestBed, fakeAsync, tick } from '@angular/core/testing';
import { NotificationService, Notification, friendlyMessage } from './notification.service';
import { NotificationsComponent } from './notifications.component';
import { NotificationsModule } from './notifications.module';

describe('Notificaciones de GUI', () => {
  it('retira errores, advertencias e información al cumplir cinco segundos', fakeAsync(() => {
    const service = TestBed.inject(NotificationService);
    let messages: Notification[] = [];
    service.messages$.subscribe((value) => (messages = value));
    service.show('Cambios guardados', 'success');
    service.show('Revisa la fecha', 'warning');
    service.show('No se pudo guardar', 'error');
    service.show('Datos actualizados', 'info');
    tick(4999);
    expect(messages.length).toBe(4);
    tick(1);
    expect(messages.length).toBe(0);
  }));
  it('no prolonga el plazo ni duplica un aviso repetido', fakeAsync(() => {
    const service = TestBed.inject(NotificationService);
    let messages: Notification[] = [];
    service.messages$.subscribe((value) => (messages = value));
    const id = service.show('Revisa el correo', 'warning');
    tick(4900);
    expect(service.show('Revisa el correo', 'warning')).toBe(id);
    expect(messages.length).toBe(1);
    expect(service.show('Revisa el correo', 'error')).toBe(id);
    expect(messages.length).toBe(1);
    expect(messages[0].tone).toBe('error');
    tick(100);
    expect(messages.length).toBe(0);
    expect(service.show('Revisa el correo', 'warning')).not.toBe(id);
    tick(5000);
  }));
  it('usa plazos independientes y permite cerrar un aviso', fakeAsync(() => {
    const service = TestBed.inject(NotificationService);
    let messages: Notification[] = [];
    service.messages$.subscribe((value) => (messages = value));
    service.show('Primer aviso');
    tick(4000);
    const second = service.show('Segundo aviso')!;
    tick(1000);
    expect(messages.map((item) => item.id)).toEqual([second]);
    service.dismiss(second);
    expect(messages).toEqual([]);
    tick(5000);
    expect(messages).toEqual([]);
  }));
  it('muestra el aviso en el único contenedor y permite cerrarlo', fakeAsync(() => {
    TestBed.configureTestingModule({ imports: [NotificationsModule] });
    const fixture = TestBed.createComponent(NotificationsComponent);
    const service = TestBed.inject(NotificationService);
    service.show('Selecciona una ubicación', 'warning');
    fixture.detectChanges();
    const toast: HTMLElement = fixture.nativeElement.querySelector('.notification');
    expect(toast.textContent).toContain('Selecciona una ubicación');
    expect(toast.getAttribute('role')).toBe('status');
    (toast.querySelector('button') as HTMLButtonElement).click();
    fixture.detectChanges();
    expect(fixture.nativeElement.querySelector('.notification')).toBeNull();
    tick(5000);
  }));
  it('evita mensajes técnicos y conserva indicaciones concretas del negocio', () => {
    expect(friendlyMessage("Content-Type 'application/json' is not supported.")).toBe(
      'No pudimos completar esta acción. Inténtalo de nuevo.'
    );
    expect(friendlyMessage('EXEC INV.sp_Listar GUI_BP')).not.toContain('sp_Listar');
    expect(friendlyMessage('Selecciona una ubicación.')).toBe('Selecciona una ubicación.');
    expect(friendlyMessage('Registro guardado correctamente.')).toBe(
      'Listo, los cambios se guardaron.'
    );
  });
});
