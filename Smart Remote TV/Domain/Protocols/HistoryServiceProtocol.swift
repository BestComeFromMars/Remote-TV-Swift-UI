//
//  HistoryServiceProtocol.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

protocol HistoryServiceProtocol {
    func loadHistory() throws -> [ConnectionHistory]
    func append(_ record: ConnectionHistory) throws
    func clear() throws
}
