//
//  ChatView.swift
//  DatingLuck
//
//  Created by Juan.A.Roldan on 19/11/2025.
//

import SwiftUI

struct ChatView: View {
    @ObservedObject var viewModel: AuthViewModel
    let match: Match
    
    @State private var nuevoMensaje = ""
    @State private var mostrarAlertaUnmatch = false
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                
                // 1. LISTA DE MENSAJES
                ScrollViewReader { proxy in
                    listaDeMensajes(proxy: proxy)
                }
                
                // 2. BARRA DE ENTRADA
                barraDeEntrada
            }
            .navigationTitle(match.nombre)
            .navigationBarTitleDisplayMode(.inline)
            
            // --- BARRA SUPERIOR (BOTONES) ---
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cerrar") {
                        // Al cerrar, limpiamos variable por si acaso
                        viewModel.matchIdActual = ""
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        mostrarAlertaUnmatch = true
                    }) {
                        Image(systemName: "trash")
                            .foregroundColor(.red)
                    }
                }
            }
            // --- ALERTA DE UNMATCH ---
            .alert(isPresented: $mostrarAlertaUnmatch) {
                Alert(
                    title: Text("¿Deshacer Match?"),
                    message: Text("Esta acción no se puede deshacer y se borrará el chat."),
                    primaryButton: .destructive(Text("Sí, eliminar")) {
                        Task {
                            await viewModel.realizarUnmatch(matchId: match.id)
                            viewModel.matchIdActual = "" // Limpiamos antes de salir
                            dismiss()
                        }
                    },
                    secondaryButton: .cancel()
                )
            }
            // --- CICLO DE VIDA (AQUÍ ESTÁ LA MAGIA) ---
            .onAppear {
                // 1. Al entrar, le decimos al ViewModel: "Estoy leyendo ESTE chat"
                viewModel.matchIdActual = match.id
                conectarSocket()
            }
            .onDisappear {
                // 2. CRÍTICO: Al salir, le decimos: "Ya no estoy leyendo nada"
                // Esto permite que el próximo mensaje active la notificación.
                viewModel.matchIdActual = ""
            }
        }
    }
    
    // --- SUBVISTAS ---
    
    private func listaDeMensajes(proxy: ScrollViewProxy) -> some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(viewModel.mensajesActuales) { mensaje in
                    MensajeBurbuja(
                        mensaje: mensaje,
                        esMio: (mensaje.senderId?.id ?? "") == viewModel.miId
                    )
                    .id(mensaje.id)
                }
            }
            .padding()
        }
        .onChange(of: viewModel.mensajesActuales.count) { _ in
            if let ultimo = viewModel.mensajesActuales.last {
                withAnimation {
                    proxy.scrollTo(ultimo.id, anchor: .bottom)
                }
            }
        }
    }
    
    private var barraDeEntrada: some View {
        HStack(spacing: 12) {
            TextField("Escribe un mensaje...", text: $nuevoMensaje)
                .textFieldStyle(RoundedBorderTextFieldStyle())
            
            Button(action: enviarMensaje) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 35))
                    .foregroundColor(nuevoMensaje.isEmpty ? .gray : .pink)
            }
            .disabled(nuevoMensaje.isEmpty)
        }
        .padding()
        .background(Color(.systemGray6))
    }
    
    // --- LÓGICA ---
    
    private func conectarSocket() {
        // Unirse a la sala socket
        SocketService.shared.unirseASala(matchId: match.id)
        
        // Cargar historial
        Task {
            await viewModel.cargarConversacion(matchId: match.id)
        }
    }
    
    private func enviarMensaje() {
        let texto = nuevoMensaje.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !texto.isEmpty else { return }
        
        Task {
            await viewModel.enviarMensaje(matchId: match.id, mensaje: texto)
            nuevoMensaje = ""
        }
    }
}

// --- ESTRUCTURA DE LA BURBUJA ---

struct MensajeBurbuja: View {
    let mensaje: Mensaje
    let esMio: Bool
    
    var body: some View {
        HStack {
            if esMio { Spacer() }
            
            VStack(alignment: esMio ? .trailing : .leading, spacing: 4) {
                
                // Texto
                Text(mensaje.mensaje)
                    .padding()
                    .background(esMio ? Color.pink : Color.gray.opacity(0.2))
                    .foregroundColor(esMio ? .white : .primary)
                    .cornerRadius(15)
                
                // Hora
                Text(formatearHora(mensaje.timestamp))
                    .font(.caption2)
                    .foregroundColor(.gray)
                    .padding(esMio ? .trailing : .leading, 4)
            }
            .frame(maxWidth: 250, alignment: esMio ? .trailing : .leading)
            
            if !esMio { Spacer() }
        }
    }
}

// --- FUNCIÓN GLOBAL AUXILIAR ---
func formatearHora(_ fecha: Date) -> String {
    let formatter = DateFormatter()
    formatter.timeStyle = .short // Muestra "10:30 PM"
    return formatter.string(from: fecha)
}
