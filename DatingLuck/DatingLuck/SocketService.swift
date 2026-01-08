//
//  SocketService.swift
//  DatingLuck
//
//  Created by Juan.A.Roldan on 20/11/2025.
//

import Foundation
import SocketIO

class SocketService: ObservableObject {
    static let shared = SocketService() // Singleton para usarlo en toda la app
    
    // Configuración del Manager
    // NOTA: .forceWebsockets(true) es vital para que funcione bien en local
    private var manager: SocketManager?
    private var socket: SocketIOClient?
    
    @Published var mensajeRecibido: Mensaje? = nil
    
    private init() {
        // URL de tu servidor
        guard let url = URL(string: "http://127.0.0.1:3000") else { return }
        
        manager = SocketManager(socketURL: url, config: [
            .log(true),
            .compress,
            .forceWebsockets(true) // Importante para Node.js local
        ])
        
        socket = manager?.defaultSocket
        
        // Escuchar conexión
        socket?.on(clientEvent: .connect) { data, ack in
            print("⚡ Socket conectado!")
        }
        
        // Escuchar nuevos mensajes
        socket?.on("receive_message") { [weak self] data, ack in
            print("📨 Mensaje recibido por Socket")
            
            // Convertir la data cruda a nuestro objeto Mensaje
            if let dataArray = data as? [[String: Any]],
               let dict = dataArray.first,
               let mensajeData = try? JSONSerialization.data(withJSONObject: dict),
               let mensajeObj = try? self?.decodificarMensaje(data: mensajeData) {
                
                // Publicar para que la UI se entere
                DispatchQueue.main.async {
                    self?.mensajeRecibido = mensajeObj
                }
            }
        }
    }
    
    func conectar() {
        socket?.connect()
    }
    
    func desconectar() {
        socket?.disconnect()
    }
    
  

    func unirseASala(matchId: String) {
        // 1. DESEMPAQUETADO SEGURO: Verificamos que 'socket' no sea nulo
        guard let socket = socket else {
            print("⚠️ Error: El socket es nulo")
            return
        }

        // 2. Ahora sí podemos usar 'socket' (sin interrogación)
        if socket.status == .connected {
            socket.emit("join_chat", matchId)
            print("📡 Uniéndome a sala socket: \(matchId)")
        } else {
            print("⚠️ Socket desconectado, reintentando unión a sala: \(matchId)")
            // Opcional: Podrías intentar reconectar aquí si quisieras
        }
    }
    func enviarMensaje(matchId: String, senderId: String, mensaje: String) {
        let datos: [String: Any] = [
            "matchId": matchId,
            "senderId": senderId,
            "mensaje": mensaje
        ]
        socket?.emit("send_message_socket", datos)
    }
    
    
    
    
    // Helper para decodificar fechas correctamente
    private func decodificarMensaje(data: Data) throws -> Mensaje {
        let decoder = JSONDecoder()
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .iso8601)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
        
        decoder.dateDecodingStrategy = .formatted(formatter)
        return try decoder.decode(Mensaje.self, from: data)
    }
    
    
}
