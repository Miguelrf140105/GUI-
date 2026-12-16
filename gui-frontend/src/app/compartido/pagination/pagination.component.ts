import { Component, Input, Output, EventEmitter } from '@angular/core';

/** Navegación compartida: limita acciones sin cortar los datos originales del detalle. */
@Component({
  selector: 'gui-pagination',
  template: `<div class="pagination" [attr.aria-label]="label">
    <span>{{ count }} registros en esta página</span>
    <div>
      <button
        type="button"
        class="icon-button"
        [attr.aria-label]="label + ': página anterior'"
        [disabled]="busy || page === 0"
        (click)="change(-1)"
      >
        ‹
      </button>
      <span class="page-number" aria-live="polite">{{ page + 1 }}</span>
      <button
        type="button"
        class="icon-button"
        [attr.aria-label]="label + ': página siguiente'"
        [disabled]="busy || !hasMore"
        (click)="change(1)"
      >
        ›
      </button>
    </div>
  </div>`,
  styles: [':host { display: block; }'],
})
export class PaginationComponent {
  @Input() page = 0;
  @Input() count = 0;
  @Input() hasMore = false;
  @Input() busy = false;
  @Input() label = 'Registros';
  @Output() pageChange = new EventEmitter<number>();
  change(delta: number): void {
    if (this.busy || (delta < 0 && this.page === 0) || (delta > 0 && !this.hasMore)) return;
    this.pageChange.emit(this.page + delta);
  }
}
