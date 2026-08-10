//  HorizontalScrollView.swift
//  支持鼠标滚轮横向滚动 + 鼠标拖动
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI
import AppKit

// MARK: - 简单的鼠标拖动横向滚动视图
struct MouseDragScrollView: NSViewRepresentable {
    @Binding var offset: CGFloat
    let content: AnyView
    let contentWidth: CGFloat

    func makeNSView(context: Context) -> MouseScrollView {
        let sv = MouseScrollView()
        sv.hasVerticalScroller = false
        sv.hasHorizontalScroller = true
        sv.drawsBackground = false
        sv.borderType = .noBorder
        sv.autohidesScrollers = true
        sv.contentWidth = contentWidth
        sv.onScrollChange = { newOffset in
            DispatchQueue.main.async { self.offset = newOffset }
        }
        sv.setupContent(content: content)
        return sv
    }

    func updateNSView(_ nsView: MouseScrollView, context: Context) {
        nsView.contentWidth = contentWidth
        nsView.updateContent(content: content)
        let maxOffset = max(0, contentWidth - nsView.contentView.bounds.width)
        let targetX = min(max(offset, 0), maxOffset)
        if abs(nsView.contentView.bounds.origin.x - targetX) > 1 {
            nsView.contentView.scroll(to: NSPoint(x: targetX, y: 0))
            nsView.reflectScrolledClipView(nsView.contentView)
        }
    }
}

// MARK: - 自定义 NSScrollView
class MouseScrollView: NSScrollView {
    var contentWidth: CGFloat = 0
    var onScrollChange: ((CGFloat) -> Void)?
    private var hostingView: NSHostingView<AnyView>?

    func setupContent(content: AnyView) {
        let host = NSHostingView(rootView: content)
        host.autoresizingMask = []
        documentView = host
        hostingView = host
        updateContentSize()
    }

    func updateContent(content: AnyView) {
        hostingView?.rootView = content
        updateContentSize()
    }

    private func updateContentSize() {
        guard let host = hostingView else { return }
        let width = max(contentWidth, contentView.bounds.width)
        host.setFrameSize(NSSize(width: width, height: contentView.bounds.height))
    }

    // 将 origin 限制在合法范围内
    private func clampOrigin(_ x: CGFloat) -> CGFloat {
        let maxOffset = max(0, (documentView?.bounds.width ?? 0) - contentView.bounds.width)
        return min(max(x, 0), maxOffset)
    }

    private func applyScroll(to newX: CGFloat) {
        let clamped = clampOrigin(newX)
        contentView.scroll(to: NSPoint(x: clamped, y: 0))
        reflectScrolledClipView(contentView)
        onScrollChange?(clamped)
    }

    override func scrollWheel(with event: NSEvent) {
        let delta = event.scrollingDeltaX + event.scrollingDeltaY
        let clamped = max(min(delta, 10), -10)
        let currentX = contentView.bounds.origin.x
        applyScroll(to: currentX + clamped)
    }

    override func mouseDown(with event: NSEvent) {
        let startX = event.locationInWindow.x
        let startOffset = contentView.bounds.origin.x
        var lastX = startX
        var didDrag = false
        let dragThreshold: CGFloat = 4

        // 捕获拖动事件实现横向滚动
        while let e = window?.nextEvent(matching: [.leftMouseDragged, .leftMouseUp]) {
            if e.type == .leftMouseUp { break }
            let currentX = e.locationInWindow.x
            let deltaX = currentX - lastX
            lastX = currentX

            if abs(currentX - startX) > dragThreshold { didDrag = true }

            let newOffset = startOffset - deltaX
            applyScroll(to: newOffset)
        }

        // 未拖动：使用默认行为（允许按钮点击）
        if !didDrag {
            super.mouseDown(with: event)
        }
    }
}
