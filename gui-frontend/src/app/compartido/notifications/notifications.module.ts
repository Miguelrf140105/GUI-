import { NgModule } from '@angular/core';
import { CommonModule } from '@angular/common';
import { NotificationDirective } from './notification.directive';
import { NotificationsComponent } from './notifications.component';

@NgModule({
  declarations: [NotificationDirective, NotificationsComponent],
  imports: [CommonModule],
  exports: [NotificationDirective, NotificationsComponent],
})
export class NotificationsModule {}
