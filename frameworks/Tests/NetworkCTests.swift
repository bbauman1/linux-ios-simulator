import Contacts
import Dispatch
import Foundation
import Network

/// Network's C functions, and the history of the contacts
@main struct Main {
    static func main() async throws {
        // A server that answers in capitals, made with the Swift side
        let queue = DispatchQueue(label: "server"), listener = try NWListener(using: .tcp, on: .any)
        listener.newConnectionHandler = { c in
            c.start(queue: queue)
            c.receive(minimumIncompleteLength: 1, maximumLength: 100) { data, _, _, _ in
                c.send(content: Data(String(decoding: data ?? Data(), as: UTF8.self).uppercased().utf8), contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { _ in })
            }
        }
        let port: UInt16 = await withCheckedContinuation { c in
            listener.stateUpdateHandler = { if $0 == .ready { c.resume(returning: listener.port!.rawValue) } }
            listener.start(queue: queue)
        }

        let parameters = nw_parameters_create_secure_tcp(_nw_parameters_configure_protocol_disable) { tcp in
            nw_tcp_options_set_no_delay(tcp, true); nw_tcp_options_set_connection_timeout(tcp, 5)
        }
        let tcp = parameters.defaultProtocolStack.transportProtocol as? NWProtocolTCP.Options
        check(tcp?.noDelay == true && tcp?.connectionTimeout == 5, "options for TCP"); check(parameters.defaultProtocolStack.applicationProtocols.isEmpty, "TLS left out")
        let connection = nw_connection_create(nw_endpoint_create_host("127.0.0.1", "\(port)"), parameters)
        same(connection.endpoint, .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!), "endpoint")
        nw_connection_set_queue(connection, DispatchQueue(label: "client"))
        await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
            nw_connection_set_state_changed_handler(connection) { state, _ in if state == nw_connection_state_ready { c.resume() } }
            nw_connection_start(connection)
        }
        let words = Data("hello".utf8).withUnsafeBytes { DispatchData(bytes: $0) }
        nw_connection_send(connection, words as __DispatchData, _nw_content_context_default_message, true) { error in check(error == nil, "sent") }
        let answer: String = await withCheckedContinuation { c in
            nw_connection_receive(connection, 1, 100) { data, _, _, _ in c.resume(returning: String(decoding: data.map { Data($0 as DispatchData) } ?? Data(), as: UTF8.self)) }
        }
        same(answer, "HELLO", "answer"); nw_connection_cancel(connection); listener.cancel()

        // The history's token changes when the book does
        let store = CNContactStore(), before = store.currentHistoryToken
        same(store.currentHistoryToken, before, "nothing changed")
        let person = CNMutableContact(); person.givenName = "Ada"
        let save = CNSaveRequest(); save.add(person, toContainerWithIdentifier: nil); try store.execute(save)
        check(store.currentHistoryToken != before, "changed")
        finish("Network's C functions")
    }
}
