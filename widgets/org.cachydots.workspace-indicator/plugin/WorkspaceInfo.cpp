// SPDX-License-Identifier: GPL-3.0-or-later
#include "WorkspaceInfo.h"

#include <algorithm>

WorkspaceInfo::WorkspaceInfo(QObject *parent)
    : QObject(parent)
{
    connect(&m_desktopInfo, &TaskManager::VirtualDesktopInfo::desktopIdsChanged, this, &WorkspaceInfo::desktopIdsChanged);
    connect(&m_desktopInfo, &TaskManager::VirtualDesktopInfo::desktopNamesChanged, this, &WorkspaceInfo::desktopNamesChanged);
    connect(&m_desktopInfo, &TaskManager::VirtualDesktopInfo::currentDesktopChanged, this, &WorkspaceInfo::currentDesktopChanged);
}

QVariantList WorkspaceInfo::desktopIds() const
{
    return m_desktopInfo.desktopIds();
}

QStringList WorkspaceInfo::desktopNames() const
{
    return m_desktopInfo.desktopNames();
}

QVariant WorkspaceInfo::currentDesktop() const
{
    return m_desktopInfo.currentDesktop();
}

void WorkspaceInfo::activate(const QVariant &desktop)
{
    m_desktopInfo.requestActivate(desktop);
}

void WorkspaceInfo::createDesktop(int position)
{
    const auto count = m_desktopInfo.numberOfDesktops();
    const auto safePosition = std::clamp(position, 0, count);
    m_desktopInfo.requestCreateDesktop(static_cast<quint32>(safePosition));
}

void WorkspaceInfo::removeDesktop(int position)
{
    const auto count = m_desktopInfo.numberOfDesktops();
    if (count <= 1 || position < 0 || position >= count) {
        return;
    }
    m_desktopInfo.requestRemoveDesktop(static_cast<quint32>(position));
}
