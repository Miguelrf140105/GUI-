import { Component } from '@angular/core';
import { Notification, NotificationService } from './notification.service';

/** Único punto de presentación, también disponible en login y sobre las ventanas de edición. */
@Component({
  selector: 'gui-notifications',
  templateUrl: './notifications.component.html',
  styleUrls: ['./notifications.component.scss'],
})
export class NotificationsComponent {
  constructor(public notifications: NotificationService) {}
  track(_index: number, item: Notification): number {
    return item.id;
  }
}
