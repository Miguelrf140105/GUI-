import {
  Directive,
  DoCheck,
  ElementRef,
  HostListener,
  OnDestroy,
  Optional,
  Renderer2,
  Self,
} from '@angular/core';
import { Subscription } from 'rxjs';
import { NgForm, NgModel } from '@angular/forms';
import { validationMessage } from './validation-message';

import { NotificationService } from './notifications/notification.service';

/** Señala el campo inválido y envía su explicación al avisador global, sin leer su contenido. */
@Directive({
  selector:
    'input[ngModel]:not([type=hidden]):not([type=checkbox]):not([type=radio]),select[ngModel],textarea[ngModel],gui-location-picker[ngModel],gui-search-select[ngModel]',
})
export class FieldValidationDirective implements DoCheck, OnDestroy {
  private previous = '';
  private submit?: Subscription;
  constructor(
    @Self() private model: NgModel,
    private element: ElementRef<HTMLElement>,
    private renderer: Renderer2,
    private notifications: NotificationService,
    @Optional() private form: NgForm
  ) {
    this.submit = this.form?.ngSubmit.subscribe(() => (this.previous = ''));
  }
  @HostListener('focusout') onBlur(): void {
    this.previous = '';
  }
  ngDoCheck(): void {
    const host = this.element.nativeElement;
    const show = this.model.invalid && (this.model.touched || this.form?.submitted);
    if (!show) {
      this.previous = '';
      this.renderer.removeAttribute(host, 'aria-invalid');
      return;
    }
    const labelNode = host.closest('label');
    const label =
      host.getAttribute('aria-label') ||
      (labelNode
        ? Array.from(labelNode.childNodes)
            .filter((n) => n.nodeType === 3 || (n as HTMLElement).tagName === 'SPAN')
            .map((n) => n.textContent)
            .join(' ')
            .replace(/\*/g, '')
            .trim()
        : '') ||
      host.getAttribute('name') ||
      'Este campo';
    this.renderer.setAttribute(host, 'aria-invalid', 'true');
    const message = validationMessage(this.model.errors, label);
    if (message && message !== this.previous) {
      this.previous = message;
      this.notifications.show(message, 'warning');
    }
  }
  ngOnDestroy(): void {
    this.submit?.unsubscribe();
  }
}
