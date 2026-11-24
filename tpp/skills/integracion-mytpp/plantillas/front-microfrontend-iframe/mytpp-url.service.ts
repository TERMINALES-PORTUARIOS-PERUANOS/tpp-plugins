import { Injectable } from '@angular/core';
import { DomSanitizer, SafeResourceUrl } from '@angular/platform-browser';
import { environment } from '@env/environment';

/**
 * Datos de sesion del portal que tambien viajan al iframe: perfiles (p. ej. GRP_TPP_Administradores), id y tipo de
 * usuario, y el nombre de la persona (cpcPersonaEmpresa, el que muestra la cabecera del portal). El microfrontend
 * corre en otro origen y no puede leer este localStorage.
 */
const DATOS_SESION = ['cpcPerfiles', 'cpnIDUsuario', 'cpnUsuarioExterno', 'cpcPersonaEmpresa'];

/** Arma la URL segura del iframe de TPP Identity (tpp-web-aplicaciones) para cualquier pantalla MyTPP. */
@Injectable({
  providedIn: 'root',
})
export class MytppUrlService {
  constructor(private _sanitizer: DomSanitizer) {}

  /**
   * @param urlKey clave de environment con la URL base del microfrontend (p. ej. 'mytpp_auditoria').
   * @param basePath ruta interna del microfrontend (p. ej. 'mytpp/auditoria').
   */
  public getSecureUrl(
    urlKey: string,
    basePath: string,
    extraParams: Record<string, string | null> = {}
  ): SafeResourceUrl {
    const idToken = this._getFromLocalStorage('idToken');

    if (!idToken) {
      console.warn('Faltan valores necesarios en localStorage.');
      return this._trustUrl('');
    }

    const queryParams = new URLSearchParams({
      idToken: idToken,
      ...this._datosSesion(),
      ...extraParams,
    });

    const baseUrl: string = (environment as Record<string, any>)[urlKey] ?? '';
    const fullUrl = `${baseUrl}${basePath}?${queryParams.toString()}`;

    if (!this._hasSameOrigin(fullUrl, baseUrl)) {
      console.warn('La URL generada no pertenece al origen permitido.');
      return this._trustUrl('');
    }

    return this._trustUrl(fullUrl);
  }

  // Solo se invoca con '' o con una URL cuyo origen coincide con el configurado en environment.
  private _trustUrl(url: string): SafeResourceUrl {
    return this._sanitizer.bypassSecurityTrustResourceUrl(url); // NOSONAR
  }

  private _hasSameOrigin(url: string, baseUrl: string): boolean {
    try {
      return new URL(url).origin === new URL(baseUrl).origin;
    } catch {
      return false;
    }
  }

  /** Los datos de sesion que existan en localStorage (los vacios no se envian). */
  private _datosSesion(): Record<string, string> {
    const datos: Record<string, string> = {};
    for (const clave of DATOS_SESION) {
      const valor = this._getFromLocalStorage(clave);
      if (valor) {
        datos[clave] = valor;
      }
    }
    return datos;
  }

  private _getFromLocalStorage(key: string): string | null {
    try {
      return localStorage.getItem(key);
    } catch (error) {
      console.error(`Error al obtener ${key} de localStorage`, error);
      return null;
    }
  }
}
