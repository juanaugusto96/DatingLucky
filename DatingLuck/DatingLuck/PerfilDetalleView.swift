//
//  PerfilDetalleView.swift
//  DatingLuck
//
//  Created by Juan.A.Roldan on 20/11/2025.
//


import SwiftUI

struct PerfilDetalleView: View {
    let usuario: UserProfile
    @ObservedObject var viewModel: AuthViewModel
    @Environment(\.dismiss) var dismiss
    
    // Callbacks para acciones desde el detalle
    var onLike: () -> Void
    var onDislike: () -> Void
    
    // Estado para el menú de reporte
    @State private var mostrarMenuReporte = false
    
    var body: some View {
        // 1. MEDIMOS LA PANTALLA DESDE AFUERA (ESTO ES CLAVE)
        GeometryReader { mainGeo in
            ZStack(alignment: .bottom) {
                
                // 2. SCROLLVIEW
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 0) {
                        
                        // --- FOTO DE PORTADA ---
                        // Usamos el ancho fijo que medimos arriba (mainGeo.size.width)
                        if let fotos = usuario.fotos, !fotos.isEmpty {
                            fotoView(url: fotos[0])
                                .frame(width: mainGeo.size.width, height: 500)
                                .clipped()
                        } else {
                            Rectangle()
                                .fill(Color.gray.opacity(0.3))
                                .frame(width: mainGeo.size.width, height: 500)
                        }
                        
                        // --- SECCIÓN DE INFORMACIÓN ---
                        VStack(alignment: .leading, spacing: 15) {
                            // Nombre y Edad
                            HStack {
                                Text(usuario.nombre)
                                    .font(.system(size: 32, weight: .heavy))
                                
                                Text("\(usuario.edad ?? 18)")
                                    .font(.system(size: 28, weight: .regular))
                                
                                Spacer()
                            }
                            
                            // Ubicación
                            HStack {
                                Image(systemName: "location.fill")
                                    .foregroundColor(.pink)
                                Text(usuario.distanciaEnKm(desde: -34.6037, miLong: -58.3816))
                                    .font(.headline)
                                    .foregroundColor(.gray)
                            }
                            
                            Divider()
                            
                            // Bio
                            if let bio = usuario.bio, !bio.isEmpty {
                                Text("Sobre mí")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                
                                Text(bio)
                                    .font(.body)
                                    .foregroundColor(.secondary)
                                    .lineSpacing(4)
                            }
                            
                            // Género (Opcional)
                            if let genero = usuario.genero {
                                HStack {
                                    Image(systemName: "person.fill")
                                        .foregroundColor(.gray)
                                    Text(genero)
                                        .font(.subheadline)
                                        .foregroundColor(.gray)
                                }
                                .padding(.top, 5)
                            }
                        }
                        .padding(20)
                        // IMPORTANTE: Forzamos el ancho exacto de la pantalla
                        .frame(width: mainGeo.size.width)
                        .background(Color.white)
                        .clipShape(
                            UnevenRoundedRectangle(
                                topLeadingRadius: 30,
                                bottomLeadingRadius: 0,
                                bottomTrailingRadius: 0,
                                topTrailingRadius: 30
                            )
                        )
                        .offset(y: -30)
                        .padding(.bottom, -30)
                        
                        // --- EL RESTO DE LAS FOTOS ---
                        if let fotos = usuario.fotos, fotos.count > 1 {
                            ForEach(1..<fotos.count, id: \.self) { index in
                                fotoView(url: fotos[index])
                                    .frame(height: 400)
                                    // A las fotos de abajo les damos un poco de margen para estética
                                    .frame(width: mainGeo.size.width - 20)
                                    .clipShape(RoundedRectangle(cornerRadius: 15))
                                    .padding(.bottom, 15)
                            }
                        }
                        
                        Divider().padding(.vertical)
                        
                        // --- BOTÓN REPORTAR ---
                        Button(action: {
                            mostrarMenuReporte = true
                        }) {
                            HStack {
                                Image(systemName: "exclamationmark.shield.fill")
                                Text("Reportar y Bloquear a \(usuario.nombre)")
                            }
                            .foregroundColor(.red)
                            .font(.footnote)
                            .padding(.top, 10)
                            .padding(.bottom, 120)
                        }
                        .frame(width: mainGeo.size.width) // Ancho fijo
                    }
                }
                .edgesIgnoringSafeArea(.top)
                
                // 2. BOTÓN "CERRAR" (Flotante arriba izquierda)
                VStack {
                    HStack {
                        Button(action: { dismiss() }) {
                            Image(systemName: "arrow.down")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(.white)
                                .padding(10)
                                .background(Color.black.opacity(0.5))
                                .clipShape(Circle())
                        }
                        .padding(.top, 50)
                        .padding(.leading, 20)
                        Spacer()
                    }
                    Spacer()
                }
                
                // 3. BOTONES DE ACCIÓN (Flotantes abajo)
                VStack {
                    Spacer()
                    LinearGradient(colors: [.clear, .white.opacity(0.8), .white], startPoint: .top, endPoint: .bottom)
                        .frame(height: 120)
                        .allowsHitTesting(false)
                }
                .edgesIgnoringSafeArea(.bottom)
                
                HStack(spacing: 40) {
                    // Botón NOPE
                    Button(action: {
                        onDislike()
                        dismiss()
                    }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundColor(.red)
                            .padding(20)
                            .background(Color.white)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                    }
                    
                    // Botón LIKE
                    Button(action: {
                        onLike()
                        dismiss()
                    }) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundColor(.green)
                            .padding(20)
                            .background(Color.white)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                    }
                }
                .padding(.bottom, 20)
            }
        }
        // MENÚ DE REPORTE
        .confirmationDialog("Reportar Usuario", isPresented: $mostrarMenuReporte, titleVisibility: .visible) {
            Button("Comportamiento inapropiado") { reportar(motivo: "Comportamiento inapropiado") }
            Button("Perfil falso / Spam") { reportar(motivo: "Spam") }
            Button("Fotos ofensivas") { reportar(motivo: "Fotos ofensivas") }
            Button("Cancelar", role: .cancel) { }
        } message: {
            Text("Si reportas a este usuario, se bloqueará inmediatamente y no podrás verlo más.")
        }
    }
    
    // --- FUNCIONES AUXILIARES ---
    
    func reportar(motivo: String) {
        Task {
            await viewModel.reportarUsuario(idUsuarioAReportar: usuario.id, motivo: motivo)
            dismiss()
            onDislike()
        }
    }
    
    func fotoView(url: String) -> some View {
        AsyncImage(url: URL(string: url)) { image in
            image
                .resizable()
                .aspectRatio(contentMode: .fill)
        } placeholder: {
            ZStack {
                Color.gray.opacity(0.2)
                ProgressView()
            }
        }
    }
}
