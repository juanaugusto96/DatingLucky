//
//  UserModels.swift
//  DatingLuck
//
//  Created by Juan.A.Roldan on 19/11/2025.
//

import Foundation
import CoreLocation


// MODELO DE USUARIO
// MODELO DE USUARIO (ACTUALIZADO)
struct UserProfile: Identifiable, Codable {
    
    
    let id: String
    let nombre: String
    let edad: Int?
    let bio: String?
    let fotos: [String]?
    let genero: String?
    let ubicacion: UbicacionMongo? // Nuevo campo
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case nombre
        case edad
        case bio
        case fotos
        case genero
        case ubicacion
    }
    
    // Helper para calcular distancia desde MI posición
    func distanciaEnKm(desde miLat: Double, miLong: Double) -> String {
        guard let coords = ubicacion?.coordinates, coords.count == 2 else { return "Lejos" }
        
        let userLoc = CLLocation(latitude: coords[1], longitude: coords[0])
        let myLoc = CLLocation(latitude: miLat, longitude: miLong)
        
        let distanciaMetros = userLoc.distance(from: myLoc)
        let km = distanciaMetros / 1000
        
        return String(format: "%.1f km", km)
    }
}

// Estructura auxiliar para leer el JSON de MongoDB
struct UbicacionMongo: Codable {
    let type: String
    let coordinates: [Double] // [Longitud, Latitud]
}

// MODELO DE MATCH
struct Match: Identifiable, Codable {
    let id: String
    let nombre: String
    let edad: Int?
    let fotos: [String]?
    let bio: String?
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case nombre
        case edad
        case fotos
        case bio
    }
}

// MODELO DE MENSAJE
struct Mensaje: Identifiable, Codable {
    let id: String
    let matchId: String
    let senderId: SenderInfo?
    let mensaje: String
    let timestamp: Date
    let leido: Bool?
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case matchId
        case senderId
        case mensaje
        case timestamp
        case leido
    }
}

// Información del remitente
struct SenderInfo: Codable {
    let id: String
    let nombre: String
    let fotos: [String]?
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case nombre
        case fotos
    }
}

// RESPUESTAS DEL SERVIDOR
struct RespuestaRegistro: Decodable {
    let mensaje: String
    let usuarioId: String
}

struct RespuestaLike: Decodable {
    let match: Bool
    let mensaje: String
    let matchId: String?
}

struct RespuestaMatches: Decodable {
    let matches: [Match]
}

struct RespuestaMensajes: Decodable {
    let mensajes: [Mensaje]
}
