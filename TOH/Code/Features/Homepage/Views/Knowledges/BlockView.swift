//
//  BlockView.swift
//  TOH
//
//  Created by Alia on 2025/2/19.
//

import Foundation
import SwiftUI

struct BlockView: View {
    var blockName: String
    var blockImg: String
    var backgroundColor: Color
    var frontColor: Color
    var eyebrow: String? = nil
    var symbolName: String? = nil
    var detail: String? = nil
    
    var gradient: LinearGradient {
        .linearGradient(
            Gradient(colors: [.black.opacity(0.6), .black.opacity(0)]),
            startPoint: .bottom,
            endPoint: .center)
    }
    
    var body: some View {
        
        
        ZStack {
            Image(blockImg)
                .resizable()
                .scaledToFill()
                .overlay(Color.black.opacity(0.16))
            
            gradient

            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    if let symbolName {
                        Image(systemName: symbolName)
                    }
                    if let eyebrow {
                        Text(eyebrow)
                    }
                }
                .font(.caption2.weight(.bold))
                .tracking(0.7)
                .opacity(0.9)

                Spacer(minLength: 0)

                Text(blockName)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)

                if let detail {
                    HStack(spacing: 5) {
                        Text(detail).lineLimit(1)
                        Image(systemName: "arrow.right")
                    }
                    .font(.caption.weight(.medium))
                    .opacity(0.84)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(16)
        }
        .frame(width: 236, height: 158)
        .padding(.bottom, 3)
        .foregroundStyle(frontColor)
        .background(backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 15))
        .shadow(color: Color.black.opacity(0.20), radius: 9, x: 0, y: 4)
        
    }
    
}

#Preview("RamenBlockView") {
    BlockView(blockName: "日本城用語辭典", blockImg: "城堡辭典", backgroundColor: .white, frontColor: .white, eyebrow: "CASTLE GLOSSARY", symbolName: "character.book.closed.fill", detail: "從基本名詞開始認識")
}

