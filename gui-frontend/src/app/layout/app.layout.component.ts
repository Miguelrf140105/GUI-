import { Component, OnInit, OnDestroy } from '@angular/core';
import { AppLayoutService } from './service/app.layout.service';
import { AplicacionService } from '../servicios/compartido/aplicacion.service';
@Component({
  selector: 'app-layout',
  templateUrl: './app.layout.component.html',
  styles: [':host { display: contents; }'],
})
export class AppLayoutComponent implements OnInit, OnDestroy {
  constructor(public layout: AppLayoutService, public app: AplicacionService) {}
  ngOnInit(): void {
    this.app.cargar().catch((error) => (this.app.error = error.message));
  }
  ngOnDestroy(): void {
    // Una respuesta tardía de otra sesión tampoco puede restaurar sus catálogos.
    this.app.limpiarCatalogos();
  }
}
