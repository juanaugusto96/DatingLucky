//
//  MatchOverlayView.swift
//  DatingLuck
//
//  Created by Juan.A.Roldan on 20/11/2025.
//

import SwiftUI

struct MatchOverlayView: View {
    let nuevoMatch: UserProfile
    @Binding var mostrar: Bool
    @Binding var tabSeleccionada: Int // <--- NUEVO: Recibimos el control del Tab
    @ObservedObject var viewModel: AuthViewModel
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.9).edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 20) {
                Text("¡Es un Match!")
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.top, 50)
                
                Text("Tú y \(nuevoMatch.nombre) se gustan.")
                    .foregroundColor(.white.opacity(0.8))
                    .padding(.bottom, 30)
                
                HStack(spacing: -20) {
                    Circle().fill(Color.gray).frame(width: 120, height: 120)
                        .overlay(Image(systemName: "person.fill").font(.system(size: 50)).foregroundColor(.white))
                        .overlay(Circle().stroke(Color.white, lineWidth: 4))
                    
                    if let fotos = nuevoMatch.fotos, let primera = fotos.first {
                        AsyncImage(url: URL(string: primera)) { i in i.resizable().scaledToFill() } placeholder: { Color.gray }
                            .frame(width: 120, height: 120).clipShape(Circle())
                            .overlay(Circle().stroke(Color.white, lineWidth: 4))
                    }
                }
                
                Spacer()
                
                VStack(spacing: 15) {
                    // --- BOTÓN DE IR AL CHAT ---
                    Button(action: {
                        // 1. Convertimos el usuario del Feed (UserProfile) a un objeto Match
                        // Esto es necesario porque el Chat espera un objeto 'Match'
                        let matchObj = Match(
                            id: nuevoMatch.id, // Usamos el ID del usuario temporalmente hasta recargar
                            nombre: nuevoMatch.nombre,
                            edad: nuevoMatch.edad,
                            fotos: nuevoMatch.fotos,
                            bio: nuevoMatch.bio
                        )
                        
                        // 2. Configuramos el ViewModel
                        viewModel.matchSeleccionado = matchObj
                        viewModel.navegarAlChat = true
                        
                        // 3. Cambiamos de Tab (Vamos a la pestaña 1: Matches)
                        tabSeleccionada = 1
                        
                        // 4. Cerramos este Overlay
                        mostrar = false
                        
                    }) {
                        Text("Enviar Mensaje")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.pink)
                            .cornerRadius(30)
                    }
                    
                    Button(action: { mostrar = false }) {
                        Text("Seguir deslizando")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.gray.opacity(0.5))
                            .cornerRadius(30)
                    }
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 50)
            }
        }
        .transition(.opacity)
    }
}
