import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { ApiService } from '../../../servicios/http/api.service';
import { Page } from '../../../models/shared.model';
import { BuildingPlan } from './mapa.model';

@Injectable()
export class MapaService {
  constructor(private http: HttpClient, private api: ApiService) {}
  plan(): Observable<BuildingPlan> {
    return this.http.get<BuildingPlan>('assets/maps/unid-building.v1.json');
  }
  equipos(locationId: number, page: number): Observable<Page> {
    return this.api.get('/locations/' + locationId + '/assets?page=' + page);
  }
}
