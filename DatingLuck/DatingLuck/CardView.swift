//
//  CardView.swift
//  DatingLuck
//
//  Created by Juan.A.Roldan on 20/11/2025.
//
import SwiftUI

struct CardView: View {
    let usuario: UserProfile
    
    var body: some View {
        // ZStack apila capas: Fondo -> Degradado -> Texto
        ZStack(alignment: .bottomLeading) {
            
            // CAPA 1: LA FOTO DE FONDO (Ocupa todo el espacio)
            GeometryReader { geometry in
                if let fotos = usuario.fotos, !fotos.isEmpty, let primeraFoto = fotos.first {
                    AsyncImage(url: URL(string: primeraFoto)) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipped()
                    } placeholder: {
                        Color.gray.opacity(0.3)
                    }
                } else {
                    Rectangle()
                        .fill(Color.gray.opacity(0.5))
                    Image(systemName: "person.fill")
                        .font(.system(size: 100))
                        .foregroundColor(.white)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                }
            }
            
            // CAPA 2: DEGRADADO NEGRO (Para que el texto blanco se lea siempre)
            // Empieza transparente arriba y termina negro casi opaco abajo
            LinearGradient(
                gradient: Gradient(colors: [.clear, .black.opacity(0.4), .black.opacity(0.9)]),
                startPoint: .center,
                endPoint: .bottom
            )
            
            // CAPA 3: INFORMACIÓN DEL USUARIO (Encima de todo)
            VStack(alignment: .leading, spacing: 6) {
                // NOMBRE Y EDAD EN GRANDE
                HStack(alignment: .lastTextBaseline) {
                    Text(usuario.nombre)
                        .font(.system(size: 32, weight: .heavy)) // Fuente muy gruesa y grande
                    
                    if let edad = usuario.edad {
                        Text("\(edad)")
                            .font(.system(size: 24, weight: .semibold)) // Edad un poco más chica
                    }
                }
                
                // DISTANCIA (Con un icono pequeño)
                HStack(spacing: 4) {
                    Image(systemName: "location.fill")
                        .font(.caption)
                    Text(usuario.distanciaEnKm(desde: -34.6037, miLong: -58.3816))
                        .font(.subheadline)
                        .bold()
                }
                
                // BIO (Opcional, limitada a 2 líneas)
                if let bio = usuario.bio, !bio.isEmpty {
                    Text(bio)
                        .font(.body)
                        .lineLimit(2)
                        .padding(.top, 4)
                        .opacity(0.9)
                }
            }
            .padding(20) // Espacio desde los bordes
            .foregroundColor(.white) // Todo el texto blanco
            // Sombra suave al texto para mejorar lectura en fondos difíciles
            .shadow(color: .black.opacity(0.5), radius: 2, x: 0, y: 1)
        }
        // ESTILO GENERAL DE LA TARJETA
        .background(Color.white)
        .cornerRadius(15)
        // Sombra exterior de la tarjeta
        .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
    }
}
