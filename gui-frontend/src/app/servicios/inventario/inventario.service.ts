import { BusquedaProveedor } from '../../models/proveedores/proveedor.model';
import { Injectable } from '@angular/core';
import { Observable } from 'rxjs';
import { ApiService } from '../http/api.service';
import { Row, Page } from '../../models/shared.model';
@Injectable({ providedIn: 'root' })
export class InventarioService {
  constructor(private api: ApiService) {}
  /** Ficha completa con versiones de concurrencia; el código es solo de lectura. */
  edicion(id: number): Observable<Row> {
    return this.api.get('/assets/' + id + '/edit');
  }
  editar(id: number, body: Row): Observable<void> {
    return this.api.post('/assets/' + id + '/edit', body);
  }
  /** Las políticas contables se comparten; la valoración conserva una copia por unidad. */
  politicas(): Observable<Row[]> {
    return this.api.get('/depreciation/policies');
  }
  /** Catálogo completo del Excel; las cuentas sin política no se ofrecen para valorar equipos. */
  cuentasContables(page = 0): Observable<Page> {
    return this.api.get('/accounting/accounts?page=' + page);
  }
  valoracion(id: number, cutoff?: string): Observable<Row> {
    return this.api.get(
      '/assets/' + id + '/valuation' + (cutoff ? '?cutoff=' + encodeURIComponent(cutoff) : '')
    );
  }
  valorar(id: number, body: Row): Observable<void> {
    return this.api.post('/assets/' + id + '/valuation', body);
  }
  cambiarNombre(id: number, name: string, expectedName: string): Observable<Row> {
    return this.api.post('/assets/' + id + '/name', { name, expectedName });
  }
  registrar(body: Row): Observable<Row[]> {
    return this.api.post('/inventory/registrations', body);
  }
  buscar(q: string): Observable<Row> {
    return this.api.get('/assets/search?q=' + encodeURIComponent(q.trim()));
  }
  qr(token: string): Observable<Row> {
    return this.api.get('/assets/qr/' + encodeURIComponent(token));
  }
  historial(id: number): Observable<Row[]> {
    return this.api.get('/assets/' + id + '/history');
  }
  especificaciones(id: number): Observable<Row[]> {
    return this.api.get('/assets/' + id + '/specifications');
  }
  proveedor(document: string): Observable<BusquedaProveedor> {
    return this.api.get('/institutions/search?document=' + encodeURIComponent(document.trim()));
  }
}
