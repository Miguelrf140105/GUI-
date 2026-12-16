import { Component, OnDestroy, OnInit } from '@angular/core';
import { combineLatest, EMPTY, forkJoin, Subject } from 'rxjs';
import { catchError, switchMap, takeUntil, tap } from 'rxjs/operators';
import { Row } from '../../../models/shared.model';
import { CatalogosService } from '../../../servicios/compartido/catalogos.service';
import { AplicacionService } from '../../../servicios/compartido/aplicacion.service';
import { InicioSesionService } from '../../../servicios/usuarios/login/iniciar-sesion.service';
import { NotificationService } from '../../../compartido/notifications/notification.service';
import { MapaService } from './mapa.service';
import { bindPlan, BoundFloor, BoundRoom, validPlan } from './mapa.model';

/** Coordinates read-only navigation. Session changes cancel outstanding reads and clear details. */
@Component({
  selector: 'gui-mapa-edificio',
  templateUrl: './mapa-edificio.component.html',
  styleUrls: ['./mapa-edificio.component.scss'],
})
export class MapaEdificioComponent implements OnInit, OnDestroy {
  floors: BoundFloor[] = [];
  floorNumber: number | null = null;
  roomKey: string | null = null;
  assets: Row[] = [];
  asset: Row | null = null;
  qrAsset: Row | null = null;
  page = 0;
  hasMore = false;
  loading = true;
  loadingAssets = false;
  graphicError = '';
  loadError = false;
  focusRoom = false;
  private destroyed$ = new Subject<void>();
  private selection$ = new Subject<{ id: number; page: number } | null>();
  constructor(
    private api: MapaService,
    private catalogs: CatalogosService,
    public auth: InicioSesionService,
    private app: AplicacionService,
    private notices: NotificationService
  ) {}
  get floor(): BoundFloor | undefined {
    return this.floors.find((f) => f.number === this.floorNumber);
  }
  get rooms(): BoundRoom[] {
    return this.floor?.rooms.filter((r) => !!r.location) || [];
  }
  get room(): BoundRoom | undefined {
    return this.rooms.find((r) => r.key === this.roomKey);
  }
  ngOnInit(): void {
    this.selection$
      .pipe(
        switchMap((selection) => {
          this.assets = [];
          this.hasMore = false;
          this.loadingAssets = false;
          if (!selection || !this.auth.can(301) || !this.auth.can(501)) return EMPTY;
          this.loadingAssets = true;
          return this.api.equipos(selection.id, selection.page).pipe(
            tap((result) => {
              this.assets = result.rows;
              this.hasMore = result.hasMore;
              this.loadingAssets = false;
            }),
            catchError(() => {
              this.loadingAssets = false;
              this.notices.show('No pudimos cargar los equipos de este ambiente.', 'error');
              return EMPTY;
            })
          );
        }),
        takeUntil(this.destroyed$)
      )
      .subscribe();
    combineLatest([this.auth.usuario$, this.app.refresh$])
      .pipe(
        switchMap(() => {
          this.clear();
          this.loading = true;
          this.loadError = false;
          if (!this.auth.can(501)) {
            this.loading = false;
            return EMPTY;
          }
          return forkJoin([this.api.plan(), this.catalogs.arbolUbicaciones()]).pipe(
            tap(([plan, rows]) => {
              if (!validPlan(plan)) throw new Error('Plano no válido');
              this.floors = bindPlan(plan, rows);
              this.loading = false;
            }),
            catchError(() => {
              this.loading = false;
              this.loadError = true;
              this.notices.show(
                'No pudimos abrir el mapa. Puedes usar la administración de ubicaciones.',
                'error'
              );
              return EMPTY;
            })
          );
        }),
        takeUntil(this.destroyed$)
      )
      .subscribe();
  }
  /** Every navigation resets paging and cancels the previous location request. */
  selectFloor(value: number | null): void {
    this.floorNumber = value !== null && this.floors.some((f) => f.number === value) ? value : null;
    this.roomKey = null;
    this.asset = null;
    this.qrAsset = null;
    this.focusRoom = false;
    this.page = 0;
    this.selection$.next(null);
  }
  selectRoom(key: string | null): void {
    this.roomKey = this.rooms.some((r) => r.key === key) ? key : null;
    this.asset = null;
    this.qrAsset = null;
    this.page = 0;
    this.focusRoom = false;
    this.readAssets();
  }
  paginate(delta: number): void {
    if (!this.loadingAssets && (delta < 0 ? this.page > 0 : this.hasMore)) {
      this.page += delta;
      this.readAssets();
    }
  }
  openAsset(id: number): void {
    this.asset = this.assets.find((a) => a.id === id) || null;
  }
  private readAssets(): void {
    this.selection$.next(
      this.room?.location ? { id: this.room.location.id, page: this.page } : null
    );
  }
  private clear(): void {
    this.selectFloor(null);
    this.floors = [];
    this.graphicError = '';
  }
  ngOnDestroy(): void {
    this.destroyed$.next();
    this.destroyed$.complete();
    this.selection$.complete();
  }
}
