use std::io::{Read, Write};
use std::net::{TcpListener, TcpStream};
use std::time::Duration;

const VERSION: &str = env!("CARGO_PKG_VERSION");

fn respond(mut stream: TcpStream) -> std::io::Result<()> {
    stream.set_read_timeout(Some(Duration::from_secs(2)))?;
    let mut buffer = [0_u8; 4096];
    let size = stream.read(&mut buffer)?;
    let request = String::from_utf8_lossy(&buffer[..size]);
    let path = request.lines().next().and_then(|line| line.split_whitespace().nth(1)).unwrap_or("/");
    let (status, body) = match path {
        "/healthz" => ("200 OK", "{\"status\":\"ok\"}".to_string()),
        "/readyz" => ("200 OK", "{\"status\":\"ready\"}".to_string()),
        "/version" => ("200 OK", format!("{{\"service\":\"mcore-api\",\"version\":\"{VERSION}\"}}")),
        "/" => ("200 OK", "{\"service\":\"MCore Cloud API\",\"status\":\"running\"}".to_string()),
        _ => ("404 Not Found", "{\"error\":\"not_found\"}".to_string()),
    };
    let response = format!("HTTP/1.1 {status}\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\nX-Content-Type-Options: nosniff\r\n\r\n{body}", body.len());
    stream.write_all(response.as_bytes())?;
    stream.flush()
}

fn main() -> std::io::Result<()> {
    let address = std::env::var("MCORE_BIND_ADDR").unwrap_or_else(|_| "0.0.0.0:8080".to_string());
    let listener = TcpListener::bind(&address)?;
    println!("mcore-api {VERSION} listening on {address}");
    for stream in listener.incoming() {
        match stream {
            Ok(stream) => { if let Err(error) = respond(stream) { eprintln!("request error: {error}"); } }
            Err(error) => eprintln!("connection error: {error}"),
        }
    }
    Ok(())
}
