//
//  ListOnHome.swift
//  TOH
//
//  Created by Alia on 2025/5/6.
//

import SwiftUI

struct ListRamenOnHome: View {
    var isWhere: Bool
    var list: [Ramen]
    
    
    var body: some View {
        if isWhere{
            LazyHStack(alignment: .top, spacing: 16) {
                ForEach(list) { item in
                    NavigationLink{
                        RamenInfoView(ramen: item)
                    } label: {
                        RamenSingleView(ramen: item)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 30)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
    }
}

struct ListTWRamenOnHome: View {
    var isWhere: Bool
    var list: [TWRamen]
    
    
    var body: some View {
        if isWhere{
            LazyHStack(alignment: .top, spacing: 16) {
                ForEach(list) { item in
                    NavigationLink{
                        TWRamenInfoView(ramen: item)
                    } label: {
                        TWRamenSingleView(ramen: item)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 30)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
    }
}

