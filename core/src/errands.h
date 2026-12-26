#pragma once

#include <QCoreApplication>
#include <QElapsedTimer>
#include <QObject>
#include <QTimer>

#include <atomic>
#include <chrono>
#include <functional>
#include <future>
#include <map>
#include <memory>
#include <string>

// The core answers one call at a time, and the web can take minutes. Work that waits for the web is an
// errand: it runs in a thread of its own, and the view asks for its answer until it is there. In between
// the core is free for pages, covers and files.

// Set when nobody wants an errand's answer any more.
using ParallelShelfUnwanted = std::shared_ptr<std::atomic<bool>>;

// That of the errand this thread runs; null outside of one. What waits for the web looks at it now and then.
inline ParallelShelfUnwanted &parallelShelfErrandHere()
{
    static thread_local ParallelShelfUnwanted unwanted;
    return unwanted;
}

// How long one request of the view may take, all its tries together. The view waits ten minutes for an
// errand. Outside of one (a view from before them) it waits three, and the core can do nothing else meanwhile.
inline int parallelShelfWebTimeMs()
{
    return parallelShelfErrandHere() ? 560000 : 170000;
}

// Used by the core's own thread only.
class ParallelShelfErrands
{
public:
    static constexpr size_t kMost = 4;                 // at once; more wait their turn
    int keptMs = 60000;                                // one nobody asked about for so long is unwanted
    std::function<void(const std::string &)> unclaimed; // gets the answers nobody wants

    // Never taken down: a thread may outlive the wait in leave().
    static ParallelShelfErrands &one()
    {
        static auto &errands = *new ParallelShelfErrands;
        return errands;
    }

    // Starts `work` the first time `ticket` is seen. True once the answer is there; it is handed out once.
    bool ask(const std::string &ticket, const std::function<std::string()> &work, std::string *answer)
    {
        auto it = m_errands.find(ticket);
        int patience = 0;
        if (it == m_errands.end()) {
            if (m_errands.size() >= kMost)
                return false;
            const auto unwanted = std::make_shared<std::atomic<bool>>(false);
            it = m_errands.emplace(ticket, Errand { unwanted, {}, std::async(std::launch::async, [work, unwanted] {
                parallelShelfErrandHere() = unwanted;
                return work();
            }) }).first;
            m_sweeping.start();
            patience = 20;                             // some answers need no web: a wrong name, a list still fresh
        }
        it->second.asked.start();
        if (!it->second.done(patience))
            return false;
        *answer = it->second.answer.get();
        m_errands.erase(it);
        return true;
    }

    void cancel(const std::string &ticket)
    {
        const auto it = m_errands.find(ticket);
        if (it != m_errands.end())
            *it->second.unwanted = true;
    }

private:
    struct Errand {
        ParallelShelfUnwanted unwanted;
        QElapsedTimer asked;
        std::future<std::string> answer;
        bool done(int ms) const { return answer.wait_for(std::chrono::milliseconds(ms)) == std::future_status::ready; }
    };

    ParallelShelfErrands()
    {
        m_sweeping.setInterval(1000);
        QObject::connect(&m_sweeping, &QTimer::timeout, &m_sweeping, [this] { sweep(); });
        if (QCoreApplication::instance())
            QObject::connect(QCoreApplication::instance(), &QCoreApplication::aboutToQuit, &m_sweeping, [this] { leave(); });
    }

    void sweep()
    {
        for (auto it = m_errands.begin(); it != m_errands.end();) {
            Errand &errand = it->second;
            if (errand.asked.hasExpired(keptMs))
                *errand.unwanted = true;
            if (!*errand.unwanted || !errand.done(0)) {
                ++it;
                continue;
            }
            const std::string answer = errand.answer.get();
            it = m_errands.erase(it);
            if (unclaimed)
                unclaimed(answer);
        }
        if (m_errands.empty())
            m_sweeping.stop();
    }

    // Basecamp closes: nothing waits for the web any longer, or keeps Basecamp for more than a moment.
    void leave()
    {
        for (auto &errand : m_errands)
            *errand.second.unwanted = true;
        QElapsedTimer since;
        since.start();
        for (auto &errand : m_errands)
            errand.second.done(int(qMax<qint64>(0, 2000 - since.elapsed())));
        sweep();
    }

    std::map<std::string, Errand> m_errands;
    QTimer m_sweeping;
};
