//
//  NotificationBanner.swift
//  DatingLuck
//
//  Created by Juan.A.Roldan on 21/11/2025.
//

import SwiftUI

struct NotificationBanner: View {
    let titulo: String
    let mensaje: String
    var onTap: () -> Void
    var onDismiss: () -> Void
    
    var body: some View {
        VStack {
            HStack(spacing: 15) {
                // Icono o Avatar (usamos un icono genérico por simplicidad)
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.system(size: 24))
                    .foregroundColor(.white)
                    .padding(10)
                    .background(Circle().fill(Color.white.opacity(0.2)))
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(titulo)
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Text(mensaje)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.9))
                        .lineLimit(1)
                }
                
                Spacer()
                
                // Botón cerrar pequeño
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .foregroundColor(.white.opacity(0.7))
                }
            }
            .padding()
            .background(
                LinearGradient(colors: [Color.green, Color.orange], startPoint: .leading, endPoint: .trailing)
            )
            .cornerRadius(15)
            .shadow(radius: 10)
            .padding(.horizontal)
            // Gesto para abrir el chat
            .onTapGesture {
                onTap()
            }
        }
        // Animación de entrada (Deslizar desde arriba)
        .transition(.move(edge: .top).combined(with: .opacity))
        .zIndex(100) // Asegura que esté siempre encima de todo
    }
}
