import { Directive, Input, OnChanges } from '@angular/core';
import { NotificationService, NotificationTone } from './notification.service';

/** Conecta los estados locales existentes con el avisador global, sin duplicarlos dentro del formulario. */
@Directive({ selector: '[guiNotify]' })
export class NotificationDirective implements OnChanges {
  @Input() guiNotify: string | null | undefined = '';
  @Input() tone: NotificationTone = 'info';
  private id: number | null = null;
  constructor(private notifications: NotificationService) {}
  ngOnChanges(): void {
    if (this.id !== null) this.notifications.dismiss(this.id);
    this.id = this.guiNotify ? this.notifications.show(this.guiNotify, this.tone) : null;
  }
}
