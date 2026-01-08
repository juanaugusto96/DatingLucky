//
//  ContentView.swift
//  DatingLuck
//
//  Created by Juan.A.Roldan on 18/11/2025.
//


import SwiftUI

// --- 1. ESTRUCTURA PRINCIPAL (TAB BAR) ---
struct ContentView: View {
    @StateObject var viewModel = AuthViewModel()
    
    // Variables de registro
    @State private var email = ""
    @State private var password = ""
    @State private var nombre = ""
    @State private var edad = ""
    
    // Control de pestañas
    @State private var tabSeleccionada = 0
    
    var body: some View {
        ZStack {
            if viewModel.estaRegistrado {
                // --- A) VISTA PRINCIPAL CON TABS ---
                ZStack {
                    TabView(selection: $tabSeleccionada) {
                        
                        // TAB 1: FEED
                        FeedView(viewModel: viewModel)
                            .tabItem {
                                Image(systemName: "flame.fill")
                                Text("Descubrir")
                            }
                            .tag(0)
                        
                        // TAB 2: MATCHES
                        MatchesView(viewModel: viewModel)
                            .tabItem {
                                Image(systemName: "message.fill")
                                Text("Matches")
                            }
                            .tag(1)
                        
                        // TAB 3: PERFIL
                        PerfilView(viewModel: viewModel)
                            .tabItem {
                                Image(systemName: "person.crop.circle.fill")
                                Text("Perfil")
                            }
                            .tag(2)
                    }
                    .accentColor(.pink)
                    
                    // --- B) OVERLAY DE NUEVO MATCH ---
                    if viewModel.mostrarPantallaMatch, let nuevoMatch = viewModel.nuevoMatchEncontrado {
                        MatchOverlayView(
                            nuevoMatch: nuevoMatch,
                            mostrar: $viewModel.mostrarPantallaMatch,
                            tabSeleccionada: $tabSeleccionada,
                            viewModel: viewModel
                        )
                        .zIndex(99)
                    }
                }
            } else {
                // --- C) PANTALLA DE REGISTRO ---
                RegistroView(
                    email: $email,
                    password: $password,
                    nombre: $nombre,
                    edad: $edad,
                    viewModel: viewModel
                )
            }
            
            // --- D) CAPA DE ALERTAS (ERRORES) ---
            if viewModel.mostrarAlerta {
                VStack {
                    Spacer()
                    Text(viewModel.mensajeAlerta)
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.black.opacity(0.8))
                        .cornerRadius(10)
                        .padding(.bottom, 50)
                }
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                        viewModel.mostrarAlerta = false
                    }
                }
                .zIndex(100)
            }
        }
        // --- E) BANNER DE NOTIFICACIÓN (GLOBAL) ---
        // Usamos overlay en el contenedor principal para que flote sobre TODO
        .overlay(alignment: .top) {
            if viewModel.mostrarBannerNotificacion, let datos = viewModel.datosNotificacion {
                NotificationBanner(
                    titulo: datos.titulo,
                    mensaje: datos.mensaje,
                    onTap: {
                        print("🔔 Tocado banner de: \(datos.matchId)")
                        
                        if viewModel.estaRegistrado {
                            // 1. Cambiar a la pestaña de matches
                            tabSeleccionada = 1
                            
                            // 2. Buscar el match y abrir el chat
                            if let matchEncontrado = viewModel.misMatches.first(where: { $0.id == datos.matchId }) {
                                viewModel.matchSeleccionado = matchEncontrado
                                // Un pequeño delay para que la UI respire al cambiar de Tab
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                    viewModel.navegarAlChat = true
                                }
                            }
                        }
                        // 3. Ocultar banner
                        viewModel.mostrarBannerNotificacion = false
                    },
                    onDismiss: {
                        withAnimation {
                            viewModel.mostrarBannerNotificacion = false
                        }
                    }
                )
                .padding(.top, 60) // Espacio para isla dinámica
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(101) // Asegura que esté siempre encima de todo
            }
        }
    }
}

// --- 2. VISTA DEL FEED ---
struct FeedView: View {
    @ObservedObject var viewModel: AuthViewModel
    @State private var mostrarFiltros = false
    
    var body: some View {
        VStack(spacing: 0) {
            // HEADER
            HStack {
                Image(systemName: "flame.fill").font(.system(size: 28)).foregroundColor(.pink)
                Text("DatingLuck").font(.system(size: 24, weight: .heavy, design: .rounded))
                Spacer()
                Button(action: { mostrarFiltros = true }) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 22)).foregroundColor(.gray)
                        .padding(8).background(Color.gray.opacity(0.1)).clipShape(Circle())
                }
            }
            .padding(.horizontal).padding(.vertical, 10)
            
            // ZONA DE CARTAS
            ZStack {
                if viewModel.usuarios.isEmpty {
                    VStack(spacing: 20) {
                        ZStack {
                            Circle().fill(Color.gray.opacity(0.1)).frame(width: 100, height: 100)
                            Image(systemName: "person.3.fill").font(.system(size: 40)).foregroundColor(.gray)
                        }
                        Text("No hay más perfiles cerca").font(.headline).foregroundColor(.gray)
                        Button(action: { Task { await viewModel.cargarFeed() } }) {
                            Text("Recargar").fontWeight(.bold).foregroundColor(.white)
                                .padding(.horizontal, 30).padding(.vertical, 12)
                                .background(Color.pink).cornerRadius(25)
                        }
                    }
                } else {
                    ForEach(viewModel.usuarios.reversed()) { usuario in
                        StackCardView(usuario: usuario, viewModel: viewModel)
                    }
                }
            }
            .padding(.horizontal, 8).padding(.bottom, 10)
            Spacer(minLength: 0)
        }
        .sheet(isPresented: $mostrarFiltros) {
            FiltersView(viewModel: viewModel)
        }
    }
}

// --- 3. LOGICA DE LA CARTA ---
struct StackCardView: View {
    let usuario: UserProfile
    @ObservedObject var viewModel: AuthViewModel
    @State private var offset = CGSize.zero
    @State private var mostrarDetalle = false
    
    var body: some View {
        CardView(usuario: usuario)
            .offset(x: offset.width, y: offset.height * 0.4)
            .rotationEffect(.degrees(Double(offset.width / 20)))
            .gesture(
                DragGesture()
                    .onChanged { gesture in offset = gesture.translation }
                    .onEnded { _ in
                        withAnimation {
                            if offset.width > 150 { swipeRight() }
                            else if offset.width < -150 { swipeLeft() }
                            else { offset = .zero }
                        }
                    }
            )
            .onTapGesture { mostrarDetalle = true }
            .fullScreenCover(isPresented: $mostrarDetalle) {
                PerfilDetalleView(
                    usuario: usuario,
                    viewModel: viewModel,
                    onLike: { swipeRight() },
                    onDislike: { swipeLeft() }
                )
            }
    }
    
    func swipeRight() {
        offset = CGSize(width: 500, height: 0)
        Task {
            await viewModel.enviarLike(al: usuario)
            eliminarTarjeta()
        }
    }
    
    func swipeLeft() {
        offset = CGSize(width: -500, height: 0)
        eliminarTarjeta()
    }
    
    func eliminarTarjeta() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            if let index = viewModel.usuarios.firstIndex(where: { $0.id == usuario.id }) {
                viewModel.usuarios.remove(at: index)
            }
        }
    }
}

// --- 4. VISTA DE REGISTRO ---
struct RegistroView: View {
    @Binding var email: String
    @Binding var password: String
    @Binding var nombre: String
    @Binding var edad: String
    @ObservedObject var viewModel: AuthViewModel
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 25) {
                    Text("DatingLuck").font(.system(size: 40, weight: .heavy, design: .rounded)).foregroundColor(.pink).padding(.top, 50)
                    Text("Crea tu cuenta").font(.title2).bold()
                    
                    VStack(spacing: 15) {
                        TextField("Nombre", text: $nombre).textFieldStyle(RoundedBorderTextFieldStyle())
                        TextField("Email", text: $email).textFieldStyle(RoundedBorderTextFieldStyle())
                            .autocapitalization(.none).keyboardType(.emailAddress)
                        TextField("Edad", text: $edad).textFieldStyle(RoundedBorderTextFieldStyle()).keyboardType(.numberPad)
                        SecureField("Contraseña", text: $password).textFieldStyle(RoundedBorderTextFieldStyle())
                    }
                    .padding(.horizontal)
                    
                    Button(action: {
                        Task { await viewModel.registrarUsuario(email: email, pass: password, nombre: nombre, edad: edad) }
                    }) {
                        if viewModel.isLoading { ProgressView() } else {
                            Text("Registrarse").font(.headline).frame(maxWidth: .infinity).padding()
                                .background(Color.pink).foregroundColor(.white).cornerRadius(15)
                        }
                    }
                    .padding(.horizontal).disabled(viewModel.isLoading)
                    Spacer()
                }
                .padding()
            }
            .navigationBarHidden(true)
        }
    }
}

// --- 5. VISTA DE MATCHES ---
struct MatchesView: View {
    @ObservedObject var viewModel: AuthViewModel
    
    var body: some View {
        NavigationView {
            VStack {
                if viewModel.misMatches.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "heart.slash").font(.system(size: 60)).foregroundColor(.gray)
                        Text("Aún no tienes matches").font(.title3).foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(viewModel.misMatches) { match in
                        Button(action: {
                            viewModel.matchSeleccionado = match
                            viewModel.navegarAlChat = true
                        }) {
                            HStack(spacing: 15) {
                                if let fotos = match.fotos, !fotos.isEmpty, let primeraFoto = fotos.first {
                                    AsyncImage(url: URL(string: primeraFoto)) { image in
                                        image.resizable().scaledToFill()
                                    } placeholder: { Color.gray.opacity(0.3) }
                                        .frame(width: 60, height: 60).clipShape(Circle())
                                } else {
                                    Circle().fill(Color.pink.opacity(0.3)).frame(width: 60, height: 60)
                                        .overlay(Text(String(match.nombre.prefix(1))).font(.title))
                                }
                                VStack(alignment: .leading) {
                                    Text(match.nombre).font(.headline)
                                    if let edad = match.edad { Text("\(edad) años").font(.subheadline).foregroundColor(.secondary) }
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundColor(.gray)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Tus Matches")
            .onAppear { Task { await viewModel.cargarMisMatches() } }
            // AQUÍ ES DONDE SE ABRE EL CHAT
            .sheet(isPresented: $viewModel.navegarAlChat) {
                if let match = viewModel.matchSeleccionado {
                    ChatView(viewModel: viewModel, match: match)
                }
            }
        }
    }
}
