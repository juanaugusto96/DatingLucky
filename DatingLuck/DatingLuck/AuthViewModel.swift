//
//  AuthViewModel.swift
//  DatingLuck
//
//  Created by Juan.A.Roldan on 19/11/2025.
//

import Foundation
import SwiftUI
import Combine // <--- IMPORTANTE

@MainActor
class AuthViewModel: ObservableObject {
    // Estados
    @Published var isLoading = false
    @Published var miId: String = ""
    @Published var mensajeAlerta = ""
    @Published var mostrarAlerta = false
    @Published var estaRegistrado = false
    @Published var filtroDistancia: Double = 50000 // Metros
    @Published var filtroEdadMin: Double = 18
    @Published var filtroEdadMax: Double = 50
    @Published var generoInteres: String = "Todos"
    @Published var navegarAlChat = false
    
    // Datos
    @Published var usuarios: [UserProfile] = []
    @Published var misMatches: [Match] = []
    @Published var mensajesActuales: [Mensaje] = []
    
    // Match seleccionado para chatear
    @Published var matchSeleccionado: Match?
    @Published var matchIdActual: String = ""
    
    @Published var nuevoMatchEncontrado: UserProfile? = nil
    @Published var mostrarPantallaMatch = false
    
    @Published var miPerfil: UserProfile?
    
    // Notificaciones
    @Published var mostrarBannerNotificacion = false
    @Published var datosNotificacion: (titulo: String, mensaje: String, matchId: String)? = nil
    
    // ⚠️ VARIABLE NECESARIA PARA .sink
    var cancellables = Set<AnyCancellable>()
    
    // URL DEL SERVIDOR (RENDER)
    let baseURL = "https://dating-lucky-server.onrender.com"
    
    // INIT: Escuchamos al Socket (VERSIÓN PRO CON .sink)
    init() {
        SocketService.shared.conectar()
        
        SocketService.shared.$mensajeRecibido
            .receive(on: RunLoop.main) // Aseguramos que la UI se actualice en el hilo principal
            .sink { [weak self] nuevoMensaje in
                guard let self = self, let mensaje = nuevoMensaje else { return }
                
                // CASO 1: Estoy DENTRO del chat con esa persona
                if mensaje.matchId == self.matchIdActual {
                    print("💬 Mensaje recibido en chat abierto: \(mensaje.mensaje)")
                    self.mensajesActuales.append(mensaje)
                }
                // CASO 2: Estoy AFUERA (Feed, Perfil, etc) -> MOSTRAR NOTIFICACIÓN
                else {
                    print("🔔 Notificación recibida de match: \(mensaje.matchId)")
                    // Buscar nombre del remitente
                    let nombre = self.misMatches.first(where: { $0.id == mensaje.matchId })?.nombre ?? "Nuevo Mensaje"
                    
                    // Activar banner
                    self.datosNotificacion = (titulo: nombre, mensaje: mensaje.mensaje, matchId: mensaje.matchId)
                    
                    withAnimation {
                        self.mostrarBannerNotificacion = true
                    }
                    
                    // Ocultar a los 4 seg
                    DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                        withAnimation {
                            self.mostrarBannerNotificacion = false
                        }
                    }
                }
            }
            .store(in: &cancellables)
    }
    
    // ... AQUÍ SIGUEN TODAS TUS FUNCIONES (registrarUsuario, cargarFeed, etc.) ...
    // ... NO CAMBIES NADA MÁS HACIA ABAJO, SOLO EL INIT Y LAS VARIABLES ...
    
    // FUNCIÓN 1: REGISTRAR USUARIO
    func registrarUsuario(email: String, pass: String, nombre: String, edad: String) async {
        self.isLoading = true
        print("🔵 Intentando registrar/login a: \(email)")
        
        guard let url = URL(string: "\(baseURL)/register") else { return }
        
        let datos = [
            "email": email,
            "password": pass,
            "nombre": nombre,
            "edad": Int(edad) ?? 18,
            "latitud": -34.6037,
            "longitud": -58.3816
        ] as [String : Any]
        
        do {
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: datos)
            
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 201 || httpResponse.statusCode == 200 {
                    let respuestaJSON = try JSONDecoder().decode(RespuestaRegistro.self, from: data)
                    self.miId = respuestaJSON.usuarioId
                    self.estaRegistrado = true
                    await cargarFeed()
                } else {
                    self.mensajeAlerta = "Error: \(httpResponse.statusCode)"
                    self.mostrarAlerta = true
                }
            }
        } catch {
            print("🔴 ERROR CRÍTICO: \(error)")
            self.mensajeAlerta = "Error de conexión"
            self.mostrarAlerta = true
        }
        self.isLoading = false
    }
    
    // (Copia el resto de tus funciones tal cual las tenías: cargarFeed, enviarLike, etc.)
    // Asegúrate de usar 'baseURL' en todas ellas.
    
    // FUNCIÓN 2: CARGAR FEED
    func cargarFeed() async {
        var components = URLComponents(string: "\(baseURL)/feed")
        components?.queryItems = [
            URLQueryItem(name: "myId", value: miId),
            URLQueryItem(name: "latitud", value: "-34.6037"),
            URLQueryItem(name: "longitud", value: "-58.3816"),
            URLQueryItem(name: "distanciaMax", value: String(Int(filtroDistancia))),
            URLQueryItem(name: "edadMin", value: String(Int(filtroEdadMin))),
            URLQueryItem(name: "edadMax", value: String(Int(filtroEdadMax))),
            URLQueryItem(name: "generoInteres", value: generoInteres)
        ]
        guard let url = components?.url else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let usuariosDecodificados = try JSONDecoder().decode([UserProfile].self, from: data)
            self.usuarios = usuariosDecodificados
        } catch { print("Error feed: \(error)") }
    }

    // FUNCIÓN 3: ENVIAR LIKE
    func enviarLike(al usuario: UserProfile) async {
        guard let url = URL(string: "\(baseURL)/like") else { return }
        let body: [String: String] = ["myId": self.miId, "targetId": usuario.id]
        do {
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(body)
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                let respuesta = try JSONDecoder().decode(RespuestaLike.self, from: data)
                if respuesta.match {
                    await MainActor.run {
                        self.nuevoMatchEncontrado = usuario
                        self.mostrarPantallaMatch = true
                    }
                    await cargarMisMatches()
                }
            }
        } catch { print("Error like: \(error)") }
    }

    // FUNCIÓN 4: CARGAR MIS MATCHES (Y UNIRSE A LOS SOCKETS)
        func cargarMisMatches() async {
            guard let url = URL(string: "\(baseURL)/my-matches/\(miId)") else { return }
            
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                let respuesta = try JSONDecoder().decode(RespuestaMatches.self, from: data)
                
                await MainActor.run {
                    self.misMatches = respuesta.matches
                    
                    // --- NUEVO: MAGIA DE NOTIFICACIONES ---
                    // Recorremos todos los matches y nos unimos a sus salas de chat
                    // para poder escuchar mensajes aunque estemos en el Feed.
                    for match in self.misMatches {
                        SocketService.shared.unirseASala(matchId: match.id)
                    }
                }
                
            } catch {
                print("Error matches: \(error)")
            }
        }

    // FUNCIÓN 5: SUBIR FOTOS
    func subirFotos(imagenes: [UIImage]) async {
        guard let url = URL(string: "\(baseURL)/upload-photos") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"userId\"\r\n\r\n".data(using: .utf8)!)
        body.append("\(miId)\r\n".data(using: .utf8)!)
        for (index, imagen) in imagenes.enumerated() {
            if let imageData = imagen.jpegData(compressionQuality: 0.5) { // 0.5 para optimizar subida
                body.append("--\(boundary)\r\n".data(using: .utf8)!)
                body.append("Content-Disposition: form-data; name=\"fotos\"; filename=\"foto\(index).jpg\"\r\n".data(using: .utf8)!)
                body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
                body.append(imageData)
                body.append("\r\n".data(using: .utf8)!)
            }
        }
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                self.mensajeAlerta = "Fotos subidas"; self.mostrarAlerta = true
            }
        } catch { print("Error subiendo fotos: \(error)") }
    }

    // FUNCIÓN 6: ACTUALIZAR PERFIL
    func actualizarPerfil(bio: String, genero: String) async {
        guard let url = URL(string: "\(baseURL)/update-profile") else { return }
        let body = ["userId": miId, "bio": bio, "genero": genero]
        do {
            var request = URLRequest(url: url); request.httpMethod = "PUT"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(body)
            try await URLSession.shared.data(for: request)
            self.mensajeAlerta = "Perfil actualizado"; self.mostrarAlerta = true
        } catch { print("Error update profile: \(error)") }
    }

    // FUNCIÓN 7: ENVIAR MENSAJE
    func enviarMensaje(matchId: String, mensaje: String) async {
        SocketService.shared.enviarMensaje(matchId: matchId, senderId: miId, mensaje: mensaje)
    }

    // FUNCIÓN 8: CARGAR CONVERSACIÓN
    func cargarConversacion(matchId: String) async {
        guard let url = URL(string: "\(baseURL)/conversation/\(matchId)") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoder = JSONDecoder()
            // Estrategia doble para fechas por si acaso
            let formatter = DateFormatter(); formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
            decoder.dateDecodingStrategy = .formatted(formatter)
            
            do {
                let respuesta = try decoder.decode(RespuestaMensajes.self, from: data)
                self.mensajesActuales = respuesta.mensajes
            } catch {
                let decoderISO = JSONDecoder(); decoderISO.dateDecodingStrategy = .iso8601
                let respuesta = try decoderISO.decode(RespuestaMensajes.self, from: data)
                self.mensajesActuales = respuesta.mensajes
            }
        } catch { print("Error chat: \(error)") }
    }

    // FUNCIÓN 9: UNMATCH
    func realizarUnmatch(matchId: String) async {
        guard let url = URL(string: "\(baseURL)/unmatch") else { return }
        let body = ["userId": miId, "matchId": matchId]
        do {
            var request = URLRequest(url: url); request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(body)
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                await MainActor.run {
                    self.misMatches.removeAll { $0.id == matchId }
                    self.matchSeleccionado = nil
                }
            }
        } catch { print("Error unmatch: \(error)") }
    }

    // FUNCIÓN 10: BORRAR FOTO
    func borrarFoto(urlFoto: String) async {
        guard let url = URL(string: "\(baseURL)/delete-photo") else { return }
        let body = ["userId": miId, "photoUrl": urlFoto]
        do {
            var request = URLRequest(url: url); request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(body)
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                await cargarMiPerfil()
            }
        } catch { print("Error borrar foto: \(error)") }
    }

    // FUNCIÓN 11: CARGAR MI PERFIL
    func cargarMiPerfil() async {
        guard !miId.isEmpty, let url = URL(string: "\(baseURL)/users/\(miId)") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let perfil = try JSONDecoder().decode(UserProfile.self, from: data)
            await MainActor.run { self.miPerfil = perfil }
        } catch { print("Error cargar mi perfil: \(error)") }
    }

    // FUNCIÓN 12: CERRAR SESIÓN
    func cerrarSesion() {
        self.miId = ""
        self.estaRegistrado = false
        self.usuarios = []
        self.misMatches = []
        self.mensajesActuales = []
        SocketService.shared.desconectar()
    }
    
    // FUNCIÓN 13: REPORTAR USUARIO
    func reportarUsuario(idUsuarioAReportar: String, motivo: String) async {
        guard let url = URL(string: "\(baseURL)/report") else { return }
        let body = ["denuncianteId": miId, "denunciadoId": idUsuarioAReportar, "motivo": motivo]
        do {
            var request = URLRequest(url: url); request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(body)
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                await MainActor.run {
                    self.usuarios.removeAll { $0.id == idUsuarioAReportar }
                    self.misMatches.removeAll { $0.id == idUsuarioAReportar }
                    self.mensajeAlerta = "Usuario reportado."; self.mostrarAlerta = true
                }
            }
        } catch { print("Error reportar: \(error)") }
    }
}
