import { NgModule } from '@angular/core';
import { SharedModule } from '../../compartido/shared.module';
import { UbicacionesRoutingModule } from './ubicaciones-routing.module';
import { UbicacionesComponent } from './ubicaciones.component';
import { MapaEdificioComponent } from './mapa/mapa-edificio.component';
import { BuildingSceneComponent } from './mapa/building-scene.component';
import { MapaService } from './mapa/mapa.service';
@NgModule({
  declarations: [UbicacionesComponent, MapaEdificioComponent, BuildingSceneComponent],
  providers: [MapaService],
  imports: [SharedModule, UbicacionesRoutingModule],
})
export class UbicacionesModule {}
